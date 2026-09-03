// Called by the Flutter client right after an Android purchase completes,
// for a fast initial confirmation. Unlike apple-iap-sync (which trusts
// whatever the client reports), this function requires a real Google Play
// purchase token and verifies it against the Android Publisher API before
// writing anything — a client can't fabricate a subscription here.

const corsHeaders = {
  "Content-Type": "application/json",
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
const androidPackageName = Deno.env.get("ANDROID_PACKAGE_NAME") ?? "";

type SyncBody = {
  user_id?: string;
  product_id?: string;
  purchase_id?: string | null;
  verification_data?: {
    local?: string | null;
    server?: string | null;
    source?: string | null;
  } | null;
};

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
  if (!androidPackageName) {
    return jsonResponse({ error: "Missing ANDROID_PACKAGE_NAME." }, 500);
  }

  try {
    const body = (await request.json()) as SyncBody;
    const userId = (body.user_id ?? "").trim();
    const claimedProductId = (body.product_id ?? "").trim();
    const purchaseToken = (body.verification_data?.server ?? "").trim();

    if (!userId || !claimedProductId) {
      return jsonResponse({ error: "user_id and product_id are required." }, 400);
    }
    if (!purchaseToken) {
      return jsonResponse(
        { error: "A Google Play purchase token (verification_data.server) is required." },
        400,
      );
    }

    const purchase = await fetchSubscriptionPurchase(
      androidPackageName,
      purchaseToken,
    );
    if (!purchase) {
      return jsonResponse(
        { error: "Could not verify this purchase with Google Play." },
        502,
      );
    }

    const lineItem = purchase.lineItems?.[0];
    const productId = lineItem?.productId ?? "";
    if (productId && productId !== claimedProductId) {
      return jsonResponse(
        { error: "Purchase token does not match the claimed product." },
        400,
      );
    }

    const expectedToken = appAccountTokenForUser(userId);
    const actualToken =
      purchase.externalAccountIdentifiers?.obfuscatedExternalAccountId ?? "";
    if (actualToken && actualToken !== expectedToken) {
      return jsonResponse(
        { error: "This purchase belongs to a different account." },
        403,
      );
    }

    const plan = planFromProductId(productId || claimedProductId);
    const mapped = mapSubscriptionState(purchase.subscriptionState ?? "", lineItem);
    const renewalDate = lineItem?.expiryTime ?? new Date().toISOString();

    const payload = {
      user_id: userId,
      app_account_token: expectedToken,
      product_id: productId || claimedProductId,
      plan,
      status: mapped.status,
      started_at: purchase.startTime ?? new Date().toISOString(),
      renewal_date: renewalDate,
      cancel_at: mapped.cancelAtPeriodEnd ? renewalDate : mapped.cancelAt,
      will_cancel_at_period_end: mapped.cancelAtPeriodEnd,
      original_transaction_id: purchaseToken,
      latest_transaction_id: purchase.latestOrderId ?? body.purchase_id ?? null,
      environment: purchase.testPurchase ? "google_play_test" : "google_play",
      raw_payload: { purchase },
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
          Prefer: "resolution=merge-duplicates,return=representation",
        },
        body: JSON.stringify(payload),
      },
    );

    const data = await response.json();
    if (!response.ok) {
      return jsonResponse({ error: data }, response.status);
    }

    return jsonResponse({ membership: data[0] ?? null });
  } catch (error) {
    console.error("google-play-sync error", error);
    return jsonResponse(
      { error: error instanceof Error ? error.message : "Unexpected sync error." },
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
// Duplicated verbatim from google-play-webhook — this repo's convention is
// per-function duplication rather than a shared module (no _shared/ dir).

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

// --- Same deterministic-UUID token derivation used everywhere else
// (apple-iap-webhook, google-play-webhook, and the Flutter client's
// _appAccountTokenForUser) ---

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
