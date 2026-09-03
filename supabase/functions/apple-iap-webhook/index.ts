const corsHeaders = {
  "Content-Type": "application/json",
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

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

  try {
    const body = await request.json();
    const signedPayload = `${body?.signedPayload ?? ""}`.trim();
    if (!signedPayload) {
      return jsonResponse({ error: "signedPayload is required." }, 400);
    }

    const notification = decodeJwtPayload(signedPayload);
    const data = (notification.data ?? {}) as Record<string, unknown>;
    const signedTransactionInfo = `${data["signedTransactionInfo"] ?? ""}`;
    const signedRenewalInfo = `${data["signedRenewalInfo"] ?? ""}`;
    const transaction = signedTransactionInfo
      ? decodeJwtPayload(signedTransactionInfo)
      : {};
    const renewalInfo = signedRenewalInfo
      ? decodeJwtPayload(signedRenewalInfo)
      : {};

    const notificationType = `${notification.notificationType ?? ""}`;
    const subtype = `${notification.subtype ?? ""}`;
    const appAccountToken = `${transaction.appAccountToken ?? ""}`.trim();
    const productId = `${transaction.productId ?? ""}`.trim();
    const originalTransactionId =
      `${transaction.originalTransactionId ?? ""}`.trim();
    const transactionId = `${transaction.transactionId ?? ""}`.trim();

    const userId = await findUserIdByToken(appAccountToken);
    if (!userId) {
      return jsonResponse({
        ok: true,
        ignored: true,
        reason: "No subscription membership matched appAccountToken.",
      });
    }

    const plan = planFromProductId(productId);
    const renewalDate = toIsoDate(transaction.expiresDate);
    const purchaseDate =
      toIsoDate(transaction.purchaseDate) ?? new Date().toISOString();

    const mapped = mapNotificationStatus(
      notificationType,
      subtype,
      renewalInfo,
    );

    const payload = {
      user_id: userId,
      app_account_token: appAccountToken || null,
      product_id: productId || null,
      plan,
      status: mapped.status,
      started_at: purchaseDate,
      renewal_date: renewalDate ?? new Date().toISOString(),
      cancel_at: mapped.cancelAtPeriodEnd ? renewalDate : mapped.cancelAt,
      will_cancel_at_period_end: mapped.cancelAtPeriodEnd,
      original_transaction_id: originalTransactionId || null,
      latest_transaction_id: transactionId || null,
      environment: `${notification.environment ?? ""}` || "app_store",
      raw_payload: {
        notification,
        transaction,
        renewalInfo,
      },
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
    console.error("apple-iap-webhook error", error);
    return jsonResponse(
      {
        error:
          error instanceof Error ? error.message : "Unexpected webhook error.",
      },
      500,
    );
  }
});

async function findUserIdByToken(
  appAccountToken: string,
): Promise<string | null> {
  if (!appAccountToken) {
    return null;
  }

  const membershipResponse = await fetch(
    `${supabaseUrl}/rest/v1/subscription_memberships?app_account_token=eq.${encodeURIComponent(appAccountToken)}&select=user_id&limit=1`,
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
  return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-${hex.slice(12, 16)}-${hex.slice(16, 20)}-${hex.slice(20, 32)}`;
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

function mapNotificationStatus(
  notificationType: string,
  subtype: string,
  renewalInfo: Record<string, unknown>,
) {
  const autoRenewStatus = `${renewalInfo.autoRenewStatus ?? ""}`.trim();
  switch (notificationType) {
    case "SUBSCRIBED":
    case "DID_RENEW":
    case "DID_RECOVER":
      return { status: "active", cancelAtPeriodEnd: false, cancelAt: null };
    case "DID_CHANGE_RENEWAL_STATUS":
      return {
        status: "active",
        cancelAtPeriodEnd:
          subtype === "AUTO_RENEW_DISABLED" || autoRenewStatus === "0",
        cancelAt: null,
      };
    case "DID_FAIL_TO_RENEW":
      return {
        status: "billing_retry",
        cancelAtPeriodEnd: false,
        cancelAt: null,
      };
    case "EXPIRED":
    case "GRACE_PERIOD_EXPIRED":
      return { status: "expired", cancelAtPeriodEnd: false, cancelAt: null };
    case "REVOKE":
    case "REFUND":
      return {
        status: "revoked",
        cancelAtPeriodEnd: false,
        cancelAt: new Date().toISOString(),
      };
    default:
      return { status: "active", cancelAtPeriodEnd: false, cancelAt: null };
  }
}

function planFromProductId(productId: string): "free" | "monthly" | "yearly" {
  switch (productId) {
    case "imh_monthly_offer":
    case "imh_monthly_original":
    case "imh_family_monthly":
    case "imh_1m":
      return "monthly";
    case "imh_annual_offer":
    case "imh_annual_original":
    case "imh_family_annual":
    case "imh_12m":
      return "yearly";
    default:
      return "free";
  }
}

function decodeJwtPayload(token: string): Record<string, unknown> {
  const parts = token.split(".");
  if (parts.length < 2) {
    throw new Error("Invalid JWT payload.");
  }
  return JSON.parse(decodeBase64Url(parts[1]));
}

function decodeBase64Url(input: string): string {
  const normalized = input.replace(/-/g, "+").replace(/_/g, "/");
  const padded = normalized.padEnd(
    normalized.length + ((4 - (normalized.length % 4)) % 4),
    "=",
  );
  return atob(padded);
}

function toIsoDate(value: unknown): string | null {
  const raw = `${value ?? ""}`.trim();
  if (!raw) {
    return null;
  }

  const numeric = Number(raw);
  if (!Number.isNaN(numeric) && Number.isFinite(numeric)) {
    return new Date(numeric).toISOString();
  }

  const parsed = new Date(raw);
  return Number.isNaN(parsed.valueOf()) ? null : parsed.toISOString();
}

function jsonResponse(body: Record<string, unknown>, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: corsHeaders,
  });
}
