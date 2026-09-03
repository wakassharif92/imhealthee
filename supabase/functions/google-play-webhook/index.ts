// Receives Google Play Real-time Developer Notifications (RTDN) via a
// Pub/Sub push subscription. Unlike Apple's signed notifications, Google's
// RTDN payload only says "something changed for this purchase token" — it
// is never trusted directly. Every notification triggers a follow-up call
// to the Android Publisher API to fetch the authoritative subscription
// state before anything is written.

const corsHeaders = {
  "Content-Type": "application/json",
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
const androidPackageName = Deno.env.get("ANDROID_PACKAGE_NAME") ?? "";
const webhookSecret = Deno.env.get("GOOGLE_PLAY_WEBHOOK_SECRET") ?? "";

type SubscriptionPurchaseV2 = {
  startTime?: string;
  subscriptionState?: string;
  latestOrderId?: string;
  lineItems?: Array<{
    productId?: string;
    expiryTime?: string;
    autoRenewingPlan?: { autoRenewEnabled?: boolean };
  }>;
  externalAccountIdentifiers?: {
    obfuscatedExternalAccountId?: string;
  };
  testPurchase?: Record<string, unknown>;
};

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (!supabaseUrl || !serviceRoleKey) {
    return jsonResponse(
      { error: "Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY." },
      500,
    );
  }

  const url = new URL(request.url);
  if (webhookSecret && url.searchParams.get("secret") !== webhookSecret) {
    return jsonResponse({ error: "Invalid secret." }, 401);
  }

  try {
    const body = await request.json();
    const dataB64 = `${body?.message?.data ?? ""}`;
    if (!dataB64) {
      return jsonResponse({ ok: true, ignored: true, reason: "No message data." });
    }

    const decoded = JSON.parse(atob(dataB64)) as {
      packageName?: string;
      subscriptionNotification?: {
        notificationType?: number;
        purchaseToken?: string;
        subscriptionId?: string;
      };
      testNotification?: unknown;
    };

    const notification = decoded.subscriptionNotification;
    if (!notification) {
      // testNotification (Play Console's "Send test notification") or a
      // one-time-product notification we don't handle here — ack and stop.
      console.log("google-play-webhook: no subscriptionNotification", decoded);
      return jsonResponse({ ok: true, handled: false });
    }

    const purchaseToken = `${notification.purchaseToken ?? ""}`.trim();
    if (!purchaseToken) {
      return jsonResponse({ ok: true, ignored: true, reason: "No purchaseToken." });
    }
    if (!androidPackageName) {
      return jsonResponse({ error: "Missing ANDROID_PACKAGE_NAME." }, 500);
    }

    const purchase = await fetchSubscriptionPurchase(
      androidPackageName,
      purchaseToken,
    );
    if (!purchase) {
      // Token isn't resolvable (expired/unknown) — nothing more to do, and
      // retrying won't change that, so ack rather than making Pub/Sub retry.
      return jsonResponse({
        ok: true,
        ignored: true,
        reason: "Purchase token not found via Android Publisher API.",
      });
    }

    const appAccountToken =
      purchase.externalAccountIdentifiers?.obfuscatedExternalAccountId ?? "";
    const userId = await findUserIdByToken(appAccountToken);
    if (!userId) {
      return jsonResponse({
        ok: true,
        ignored: true,
        reason: "No subscription membership matched obfuscatedExternalAccountId.",
      });
    }

    const lineItem = purchase.lineItems?.[0];
    const productId = lineItem?.productId ?? notification.subscriptionId ?? "";
    const plan = planFromProductId(productId);

    const mapped = notification.notificationType === 12
      // SUBSCRIPTION_REVOKED — force this regardless of what a re-fetch says,
      // mirrors Apple's REVOKE/REFUND special-case.
      ? {
        status: "revoked",
        cancelAtPeriodEnd: false,
        cancelAt: new Date().toISOString(),
      }
      : mapSubscriptionState(purchase.subscriptionState ?? "", lineItem);

    const renewalDate = lineItem?.expiryTime ?? new Date().toISOString();

    const payload = {
      user_id: userId,
      app_account_token: appAccountToken || null,
      product_id: productId || null,
      plan,
      status: mapped.status,
      started_at: purchase.startTime ?? new Date().toISOString(),
      renewal_date: renewalDate,
      cancel_at: mapped.cancelAtPeriodEnd ? renewalDate : mapped.cancelAt,
      will_cancel_at_period_end: mapped.cancelAtPeriodEnd,
      original_transaction_id: purchaseToken,
      latest_transaction_id: purchase.latestOrderId ?? null,
      environment: purchase.testPurchase ? "google_play_test" : "google_play",
      raw_payload: { decoded, purchase },
      updated_at: new Date().toISOString(),
    };

    const response = await fetch(
      `${supabaseUrl}/rest/v1/subscription_memberships?on_conflict=user_id`,
      {
        method: "POST",
        headers: {
          apikey: serviceRoleKey,
          Authorization: `Bearer ${serviceRoleKey}`,
          "Content-Type": "application/json",
          Prefer: "resolution=merge-duplicates",
        },
        body: JSON.stringify(payload),
      },
    );

    if (!response.ok) {
      return jsonResponse({ error: await response.text() }, response.status);
    }

    return jsonResponse({ ok: true });
  } catch (error) {
    console.error("google-play-webhook error", error);
    return jsonResponse(
      {
        error:
          error instanceof Error ? error.message : "Unexpected webhook error.",
      },
      500,
    );
  }
});

function mapSubscriptionState(
  subscriptionState: string,
  lineItem?: {
    expiryTime?: string;
    autoRenewingPlan?: { autoRenewEnabled?: boolean };
  },
) {
  switch (subscriptionState) {
    case "SUBSCRIPTION_STATE_ACTIVE":
      return {
        status: "active",
        cancelAtPeriodEnd: lineItem?.autoRenewingPlan?.autoRenewEnabled === false,
        cancelAt: null as string | null,
      };
    case "SUBSCRIPTION_STATE_CANCELED":
      return {
        status: "active",
        cancelAtPeriodEnd: true,
        cancelAt: lineItem?.expiryTime ?? null,
      };
    case "SUBSCRIPTION_STATE_IN_GRACE_PERIOD":
      return { status: "billing_retry", cancelAtPeriodEnd: false, cancelAt: null };
    case "SUBSCRIPTION_STATE_ON_HOLD":
    case "SUBSCRIPTION_STATE_PAUSED":
    case "SUBSCRIPTION_STATE_EXPIRED":
    case "SUBSCRIPTION_STATE_PENDING":
    case "SUBSCRIPTION_STATE_PENDING_PURCHASE_CANCELED":
      return { status: "expired", cancelAtPeriodEnd: false, cancelAt: null };
    default:
      return { status: "expired", cancelAtPeriodEnd: false, cancelAt: null };
  }
}

function planFromProductId(productId: string): "free" | "monthly" | "yearly" {
  switch (productId) {
    case "imh_monthly_offer":
    case "imh_monthly_original":
    case "imh_family_monthly":
      return "monthly";
    case "imh_annual_offer":
    case "imh_annual_original":
    case "imh_family_annual":
      return "yearly";
    default:
      return "free";
  }
}

// --- Android Publisher API (Google OAuth2 service-account auth) ---

let cachedAccessToken: { token: string; expiresAt: number } | null = null;

async function getGoogleAccessToken(): Promise<string> {
  if (cachedAccessToken && Date.now() < cachedAccessToken.expiresAt - 60_000) {
    return cachedAccessToken.token;
  }

  const raw = Deno.env.get("GOOGLE_PLAY_SERVICE_ACCOUNT_JSON") ?? "";
  if (!raw) {
    throw new Error("Missing GOOGLE_PLAY_SERVICE_ACCOUNT_JSON.");
  }
  const serviceAccount = JSON.parse(raw) as {
    client_email: string;
    private_key: string;
  };

  const now = Math.floor(Date.now() / 1000);
  const header = { alg: "RS256", typ: "JWT" };
  const claims = {
    iss: serviceAccount.client_email,
    scope: "https://www.googleapis.com/auth/androidpublisher",
    aud: "https://oauth2.googleapis.com/token",
    iat: now,
    exp: now + 3600,
  };

  const encoder = new TextEncoder();
  const unsigned = `${base64UrlEncode(encoder.encode(JSON.stringify(header)))}.` +
    base64UrlEncode(encoder.encode(JSON.stringify(claims)));

  const key = await importPrivateKey(serviceAccount.private_key);
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    encoder.encode(unsigned),
  );
  const jwt = `${unsigned}.${base64UrlEncode(new Uint8Array(signature))}`;

  const response = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: jwt,
    }),
  });

  const data = await response.json();
  if (!response.ok || !data.access_token) {
    throw new Error(`Google OAuth2 token exchange failed: ${JSON.stringify(data)}`);
  }

  cachedAccessToken = {
    token: data.access_token,
    expiresAt: Date.now() + (data.expires_in ?? 3600) * 1000,
  };
  return cachedAccessToken.token;
}

async function importPrivateKey(pem: string): Promise<CryptoKey> {
  const pemBody = pem
    .replace(/-----BEGIN PRIVATE KEY-----/, "")
    .replace(/-----END PRIVATE KEY-----/, "")
    .replace(/\s+/g, "");
  const binaryDer = Uint8Array.from(atob(pemBody), (c) => c.charCodeAt(0));
  return crypto.subtle.importKey(
    "pkcs8",
    binaryDer,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
}

function base64UrlEncode(bytes: Uint8Array): string {
  let binary = "";
  for (const byte of bytes) {
    binary += String.fromCharCode(byte);
  }
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

async function fetchSubscriptionPurchase(
  packageName: string,
  purchaseToken: string,
): Promise<SubscriptionPurchaseV2 | null> {
  const accessToken = await getGoogleAccessToken();
  const url =
    `https://androidpublisher.googleapis.com/androidpublisher/v3/applications/${
      encodeURIComponent(packageName)
    }/purchases/subscriptionsv2/tokens/${encodeURIComponent(purchaseToken)}`;
  const response = await fetch(url, {
    headers: { Authorization: `Bearer ${accessToken}` },
  });
  if (!response.ok) {
    console.error(
      "Android Publisher API error",
      response.status,
      await response.text(),
    );
    return null;
  }
  return await response.json();
}

// --- User lookup (identical algorithm to the Flutter client's
// _appAccountTokenForUser and apple-iap-webhook's own copy) ---

async function findUserIdByToken(
  appAccountToken: string,
): Promise<string | null> {
  if (!appAccountToken) {
    return null;
  }

  const membershipResponse = await fetch(
    `${supabaseUrl}/rest/v1/subscription_memberships?app_account_token=eq.${
      encodeURIComponent(appAccountToken)
    }&select=user_id&limit=1`,
    {
      headers: {
        apikey: serviceRoleKey,
        Authorization: `Bearer ${serviceRoleKey}`,
      },
    },
  );

  const membershipData = await membershipResponse.json();
  if (
    membershipResponse.ok &&
    Array.isArray(membershipData) &&
    membershipData.length > 0
  ) {
    return `${membershipData[0].user_id ?? ""}`.trim() || null;
  }

  const usersResponse = await fetch(
    `${supabaseUrl}/rest/v1/app_users?select=app_user_id`,
    {
      headers: {
        apikey: serviceRoleKey,
        Authorization: `Bearer ${serviceRoleKey}`,
      },
    },
  );

  const usersData = await usersResponse.json();
  if (!usersResponse.ok || !Array.isArray(usersData)) {
    return null;
  }

  for (const row of usersData) {
    const userId = `${row.app_user_id ?? ""}`.trim();
    if (!userId) {
      continue;
    }
    if (appAccountTokenForUser(userId) == appAccountToken) {
      return userId;
    }
  }

  return null;
}

function appAccountTokenForUser(userId: string): string {
  const bytes = sha1Bytes(userId).slice(0, 16);
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  const hex = bytes.map((byte) => byte.toString(16).padStart(2, "0")).join("");
  return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${
    hex.slice(16, 20)
  }-${hex.slice(20, 32)}`;
}

function sha1Bytes(value: string): number[] {
  const buffer = new TextEncoder().encode(value);
  const hash = new Uint8Array(createSha1(buffer));
  return Array.from(hash);
}

function createSha1(message: Uint8Array): ArrayBuffer {
  const ml = message.length * 8;
  const withPadding = new Uint8Array(((message.length + 9 + 63) >> 6) << 6);
  withPadding.set(message);
  withPadding[message.length] = 0x80;

  const view = new DataView(withPadding.buffer);
  view.setUint32(withPadding.length - 4, ml, false);

  let h0 = 0x67452301;
  let h1 = 0xefcdab89;
  let h2 = 0x98badcfe;
  let h3 = 0x10325476;
  let h4 = 0xc3d2e1f0;

  const words = new Uint32Array(80);
  for (let i = 0; i < withPadding.length; i += 64) {
    for (let j = 0; j < 16; j++) {
      words[j] = view.getUint32(i + j * 4, false);
    }
    for (let j = 16; j < 80; j++) {
      words[j] = leftRotate(
        words[j - 3] ^ words[j - 8] ^ words[j - 14] ^ words[j - 16],
        1,
      );
    }

    let a = h0;
    let b = h1;
    let c = h2;
    let d = h3;
    let e = h4;

    for (let j = 0; j < 80; j++) {
      let f = 0;
      let k = 0;
      if (j < 20) {
        f = (b & c) | (~b & d);
        k = 0x5a827999;
      } else if (j < 40) {
        f = b ^ c ^ d;
        k = 0x6ed9eba1;
      } else if (j < 60) {
        f = (b & c) | (b & d) | (c & d);
        k = 0x8f1bbcdc;
      } else {
        f = b ^ c ^ d;
        k = 0xca62c1d6;
      }
      const temp = (leftRotate(a, 5) + f + e + k + words[j]) >>> 0;
      e = d;
      d = c;
      c = leftRotate(b, 30) >>> 0;
      b = a;
      a = temp;
    }

    h0 = (h0 + a) >>> 0;
    h1 = (h1 + b) >>> 0;
    h2 = (h2 + c) >>> 0;
    h3 = (h3 + d) >>> 0;
    h4 = (h4 + e) >>> 0;
  }

  const output = new ArrayBuffer(20);
  const outView = new DataView(output);
  outView.setUint32(0, h0, false);
  outView.setUint32(4, h1, false);
  outView.setUint32(8, h2, false);
  outView.setUint32(12, h3, false);
  outView.setUint32(16, h4, false);
  return output;
}

function leftRotate(value: number, bits: number): number {
  return ((value << bits) | (value >>> (32 - bits))) >>> 0;
}

function jsonResponse(body: Record<string, unknown>, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: corsHeaders,
  });
}
