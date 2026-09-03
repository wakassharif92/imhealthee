const corsHeaders = {
  "Content-Type": "application/json",
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

type SyncBody = {
  user_id?: string;
  app_account_token?: string;
  product_id?: string;
  purchase_id?: string | null;
  store?: string | null;
  status?: string | null;
  transaction_date?: string | null;
  verification_data?: Record<string, unknown> | null;
};

type LocalVerificationPayload = {
  transactionId?: string;
  originalTransactionId?: string;
  appAccountToken?: string;
  productId?: string;
  purchaseDate?: number | string;
  expiresDate?: number | string;
  environment?: string;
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

  try {
    const body = (await request.json()) as SyncBody;
    const userId = (body.user_id ?? "").trim();
    const productId = (body.product_id ?? "").trim();
    const localVerification = parseLocalVerification(body.verification_data);
    const effectiveProductId = (localVerification?.productId ?? productId).trim();
    const appAccountToken = (
      localVerification?.appAccountToken ?? body.app_account_token ?? ""
    ).trim();

    if (!userId || !effectiveProductId) {
      return jsonResponse({ error: "user_id and product_id are required." }, 400);
    }

    const plan = planFromProductId(effectiveProductId);

    const purchaseDate =
      toIsoDate(localVerification?.purchaseDate) ??
      toIsoDate(body.transaction_date) ??
      new Date().toISOString();
    const renewalDate =
      toIsoDate(localVerification?.expiresDate) ??
      inferRenewalDate(purchaseDate, plan);
    const nowIso = new Date().toISOString();
    const effectiveStatus = plan === "free"
      ? "free"
      : new Date(renewalDate).getTime() > Date.now()
      ? "active"
      : "expired";

    const payload = {
      user_id: userId,
      app_account_token: appAccountToken || null,
      product_id: effectiveProductId,
      plan,
      status: effectiveStatus,
      started_at: purchaseDate,
      renewal_date: renewalDate,
      cancel_at: null,
      will_cancel_at_period_end: false,
      original_transaction_id: localVerification?.originalTransactionId ?? null,
      latest_transaction_id:
        localVerification?.transactionId ?? body.purchase_id ?? null,
      environment: `${localVerification?.environment ?? body.store ?? "app_store"}`
        .toLowerCase(),
      raw_payload: body.verification_data ?? null,
      updated_at: nowIso,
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
    return jsonResponse(
      { error: error instanceof Error ? error.message : "Unexpected sync error." },
      500,
    );
  }
});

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

function parseLocalVerification(
  verificationData?: Record<string, unknown> | null,
): LocalVerificationPayload | null {
  const raw = `${verificationData?.local ?? ""}`.trim();
  if (!raw) {
    return null;
  }
  try {
    return JSON.parse(raw) as LocalVerificationPayload;
  } catch (_) {
    return null;
  }
}

function inferRenewalDate(startedAtIso: string, plan: string) {
  const value = new Date(startedAtIso);
  const renewal = plan === "yearly"
    ? new Date(
      Date.UTC(
        value.getUTCFullYear() + 1,
        value.getUTCMonth(),
        value.getUTCDate(),
        value.getUTCHours(),
        value.getUTCMinutes(),
        value.getUTCSeconds(),
      ),
    )
    : new Date(
      Date.UTC(
        value.getUTCFullYear(),
        value.getUTCMonth() + 1,
        value.getUTCDate(),
        value.getUTCHours(),
        value.getUTCMinutes(),
        value.getUTCSeconds(),
      ),
    );
  return renewal.toISOString();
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
