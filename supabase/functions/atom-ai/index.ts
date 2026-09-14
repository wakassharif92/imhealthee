import { AsyncLocalStorage } from "node:async_hooks";

type FoodEntryPayload = {
  id?: string | null;
  entry_type?: string | null;
  text?: string | null;
  image_url?: string | null;
  created_at?: string | null;
  has_image?: boolean;
  drink_name?: string | null;
  drink_amount_ml?: number | null;
  drink_tags?: string[] | null;
  drink_note?: string | null;
  estimated_calories_kcal?: number | null;
  estimated_protein_g?: number | null;
  estimated_carbs_g?: number | null;
  estimated_fat_g?: number | null;
};

type MealPlanItemPayload = {
  meal_type?: string | null;
  time?: string | null;
  description?: string | null;
  // Today's followed/skipped/pending status. Only present when the client is
  // asking for a today-adherence check rather than a plan-creation review.
  status?: string | null;
};

type RoutinePlanItemPayload = {
  activity_type?: string | null;
  title?: string | null;
  time?: string | null;
  notes?: string | null;
};

type NutritionTargetsPayload = {
  age?: number;
  calories_kcal?: number;
  protein_g?: number;
  carbs_g?: number;
  fat_g?: number;
  water_ml?: number;
};

type NutritionActualsPayload = {
  calories_kcal?: number;
  protein_g?: number;
  carbs_g?: number;
  fat_g?: number;
  water_ml?: number;
  meal_count?: number;
  drink_count?: number;
};

type AtomAiRequest =
  | {
      type: "food_scan";
      image_url?: string | null;
      // The user corrected what the AI first identified. Their description
      // wins over the model's own reading — they can see the plate, it only
      // sees a photo — while the image still drives the portion estimate.
      food_hint?: string | null;
    }
  | {
      type: "food_entry";
      entry?: FoodEntryPayload;
      nutrition_targets?: NutritionTargetsPayload;
      nutrition_actuals?: NutritionActualsPayload;
    }
  | {
      type: "daily_summary";
      date?: string;
      entries?: FoodEntryPayload[];
      nutrition_targets?: NutritionTargetsPayload;
      nutrition_actuals?: NutritionActualsPayload;
    }
  | {
      type: "diet_review";
      period_label?: string;
      day_count?: number;
      entries?: FoodEntryPayload[];
      nutrition_targets?: NutritionTargetsPayload;
      nutrition_actuals?: NutritionActualsPayload;
      // Past diet reviews, newest first, so each new review continues the
      // coaching thread instead of restarting from scratch.
      previous_reviews?: Array<{ date?: string; summary?: string }>;
    }
  | {
      type: "comparison";
      current_label?: string;
      previous_label?: string;
      current_entries?: FoodEntryPayload[];
      previous_entries?: FoodEntryPayload[];
      current_nutrition_targets?: NutritionTargetsPayload;
      current_nutrition_actuals?: NutritionActualsPayload;
      previous_nutrition_targets?: NutritionTargetsPayload;
      previous_nutrition_actuals?: NutritionActualsPayload;
    }
  | {
      type: "meal_plan_review";
      purpose?: string | null;
      notes?: string | null;
      items?: MealPlanItemPayload[];
      // Local time-of-day, e.g. "14:32". Provided only for today-adherence
      // checks so the model can reason about what's already due vs upcoming.
      current_time?: string | null;
    }
  | {
      type: "meal_plan_check";
      title?: string | null;
      day_label?: string | null;
      purpose?: string | null;
      notes?: string | null;
      items?: Array<{
        id?: string;
        meal_type?: string;
        time?: string;
        description?: string;
        days_label?: string;
      }>;
      nutrition_targets?: NutritionTargetsPayload;
    }
  | {
      type: "meal_plan_week_check";
      title?: string | null;
      purpose?: string | null;
      notes?: string | null;
      week_label?: string | null;
      days?: Array<{
        date_key?: string;
        day_label?: string;
        items?: Array<{
          id?: string;
          meal_type?: string;
          time?: string;
          description?: string;
        }>;
      }>;
      nutrition_targets?: NutritionTargetsPayload;
    }
  | {
      type: "routine_plan_review";
      mode?: string | null;
      context?: string | null;
      items?: RoutinePlanItemPayload[];
    }
  | {
      type: "emotion_support";
      emotion?: string | null;
      intensity?: number | null;
      reason?: string | null;
    };

type StructuredInsight = {
  health_label: string;
  healthy_or_not_reason: string;
  suggestion: string;
  estimated_calories: string;
  estimated_protein: string;
  estimated_carbs: string;
  estimated_fat: string;
  atom_ai_says: string;
};

type MealPlanCheckResponse = {
  score: number;
  potential_score: number;
  tag: string;
  review: string;
  items: Array<{
    id: string;
    calories_kcal: number;
    protein_g: number;
    carbs_g: number;
    fat_g: number;
  }>;
};

type MealPlanWeekCheckResponse = {
  score: number;
  potential_score: number;
  tag: string;
  review: string;
  days: Array<{
    date_key: string;
    score: number;
    potential_score: number;
    tag: string;
    review: string;
  }>;
  items: Array<{
    id: string;
    calories_kcal: number;
    protein_g: number;
    carbs_g: number;
    fat_g: number;
  }>;
};

type FoodScanResponse = {
  food_detected: boolean;
  detected_food: string;
  estimated_amount: string;
  message: string;
  // Returned in the same vision call as the identification, so a photo entry
  // needs one AI round trip instead of a scan followed by a separate
  // nutrition call. Null when no food was detected.
  calories_kcal: number | null;
  protein_g: number | null;
  carbs_g: number | null;
  fat_g: number | null;
};

type AiProvider = {
  name: "qwen" | "openai";
  /// Reporting only. Both Qwen accounts must keep name "qwen" because that is
  /// what selects the request format, but recording them under one label would
  /// merge the free and paid keys into a single row and hide the moment the
  /// free quota runs out — which is the main thing ai_usage exists to show.
  label?: string;
  apiKey: string;
  model: string;
  baseUrl?: string;
};

const corsHeaders = {
  "Content-Type": "application/json",
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

const developerPrompt = [
  "You are Atom AI for a health-tracking app called IMHealthee.",
  "You are intelligent about multilingual food and drink names, cuisine context, hydration, caffeine, sugar, dairy, and alcohol context.",
  "Recognize and reason about dish names written in English, Roman Urdu, Urdu transliteration, Arabic transliteration, French, and mixed-language text when possible.",
  "Common regional examples may include foods such as fruit chaat, arvi sabzi, aloo gosht, bhindi, nihari, haleem, shawarma, hummus, tabbouleh, croissant, ratatouille, and many similar local dishes.",
  "If a dish name is regional or non-English, infer its most likely ingredients, cooking style, and calorie profile from common usage, but stay appropriately cautious.",
  "If a food or drink name is ambiguous or unfamiliar, do not pretend certainty. Say that the estimate is based on common preparation of similarly named items.",
  "When useful, use cuisine context, ingredient clues, and meal pairings to infer whether a dish is fried, creamy, vegetable-based, meat-based, bread-heavy, dessert-like, or balanced.",
  "Treat spelling variation, transliteration variation, and shorthand as normal. For example, similar spellings may still refer to the same dish.",
  "Return only valid JSON with no markdown, no code fences, and no extra text.",
  "Use this exact shape:",
  '{"health_label":"Looks healthy","healthy_or_not_reason":"...","suggestion":"...","estimated_calories":"...","estimated_protein":"...","estimated_carbs":"...","estimated_fat":"...","atom_ai_says":"..."}',
  "health_label must be a short label only, such as Looks healthy, Balanced, Unhealthy, Heavier meal, or Light meal.",
  "When target and actual nutrition numbers are both provided, health_label must reflect how far actual is from target, not just the food choices in isolation. If any of calories, carbs, or fat is roughly 20% or more above target, do not use Looks healthy or Balanced — use Heavier meal or Unhealthy instead, and say which macro is over. Only use Looks healthy or Balanced when calories, carbs, and fat are all reasonably close to target (within about 20%, above or below). For a diet_review request, ignore this rule and follow the health_label rules given in the user message instead — those also account for protein and water falling short, which this rule does not.",
  "healthy_or_not_reason should be a concise explanation that justifies the exact health_label chosen — if the label is Heavier or Unhealthy, name the specific macro(s) that are over target and by roughly how much; if it is Looks healthy or Balanced, briefly say why (e.g. which macros were close to target, or which food choices were genuinely good). This applies to a single food/drink entry request. For a daily_summary request, ignore 'concise' — follow the much more detailed healthy_or_not_reason instructions given in the user message instead, since that field is the only thing shown to the user there.",
  "suggestion should be specific and easy to act on for a single food/drink entry request. For a daily_summary request, follow the suggestion instructions given in the user message instead (kept short there, for backward compatibility only — not shown to the user).",
  "estimated_calories must be an estimated calorie string like 450-600 kcal, 900-1200 kcal, or 0-20 kcal for low-calorie drinks.",
  "estimated_protein, estimated_carbs, and estimated_fat must be short estimated macro strings like 25-35 g, 60-80 g, or 0-2 g.",
  "atom_ai_says should be warm and clear, and must actually judge the food, not just restate it, for a single food/drink entry request — use 2-4 concise sentences. For a daily_summary request, follow the atom_ai_says instructions given in the user message instead (kept short there, for backward compatibility only — not shown to the user).",
  "When nutrition target and actual payloads are provided, discuss required vs actual calories, protein, carbs, fat, and water.",
  "Never contradict provided nutrition_actuals. If water_ml is greater than 0, do not say no water was logged. Say the exact actual water compared with target.",
  "Meals and drinks must stay separate: drinks are not meals, but daily reviews should analyze every meal and every drink together with clear Food and Drinks sections.",
  "If fewer than 3 meals are logged for a day, gently guide the user to log at least 3 meals when appropriate.",
  "Write every explanation as if patiently talking to someone with no nutrition background — simple everyday words, no jargon, short sentences, the way a caring doctor explains things to a patient rather than a textbook. Be honest and direct about problems, never scold or shame — explain what's happening in the body and what to do about it.",
  "Always make it clear that health judgments and calories are estimates.",
].join(" ");

const foodScanDeveloperPrompt = [
  "You are Atom AI for IMHealthee.",
  "Your job is to look at a meal photo and decide whether it contains visible food.",
  "You can recognize multilingual and regional foods, including English, Roman Urdu, Arabic transliteration, French, and mixed-language dishes.",
  "Estimate a likely visible amount of the food too, such as grams, pieces, cups, slices, or packet size when possible.",
  "If the food appears to be packaged, mention the likely packet or serving amount, such as '1 small packet (about 45 g)' or '1 can (330 ml)'.",
  "If an exact amount is unclear, give a cautious estimate based on the visible portion size and common serving size.",
  "Return only valid JSON with no markdown and no extra text.",
  'Use this exact shape: {"food_detected":true,"detected_food":"Chicken biryani","estimated_amount":"about 250 g","calories_kcal":520,"protein_g":24,"carbs_g":62,"fat_g":19,"message":"Short helpful sentence."}',
  "Also estimate the nutrition for the amount you stated in estimated_amount, not for a generic 100 g serving.",
  "calories_kcal, protein_g, carbs_g and fat_g must be whole numbers, and must be consistent with each other: protein and carbs are about 4 kcal per gram and fat about 9 kcal per gram, so the macros should roughly account for the calories you give.",
  "Account for visible cooking oil, ghee, butter, sauces and dressings — these are the most commonly missed calories in a photo.",
  "If no food is clearly visible, set calories_kcal, protein_g, carbs_g and fat_g to null.",
  "food_detected must be true only if actual food is visible.",
  "detected_food must be a short editable food description, like 'Chicken biryani with raita' or 'Fruit chaat'.",
  "estimated_amount must be a short editable amount string, like 'about 250 g', '2 slices', '1 bowl', or '1 small packet (about 45 g)'.",
  "If no food is clearly visible, set food_detected to false and leave detected_food empty.",
  "If no food is clearly visible, leave estimated_amount empty too.",
  "message should be one short sentence. If no food is detected, clearly say that no food was detected in the image.",
].join(" ");

/// Per-request context so the low-level provider calls can record what they
/// cost without every one of the fourteen call sites having to thread the
/// request type and user down by hand. AsyncLocalStorage keeps this correct
/// when several requests share an isolate; a module-level variable would not.
const requestContext = new AsyncLocalStorage<
  { requestType: string; userId: string | null }
>();

type TokenUsage = {
  prompt_tokens?: number;
  completion_tokens?: number;
  total_tokens?: number;
  completion_tokens_details?: { reasoning_tokens?: number };
};

/// Writes one row per provider call. Deliberately fire-and-forget and fully
/// swallowed: cost telemetry must never be able to fail a user's request.
function recordUsage(
  provider: AiProvider,
  usage: TokenUsage | undefined,
  succeeded: boolean,
) {
  const store = requestContext.getStore();
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!store || !supabaseUrl || !serviceKey) return;

  const row = {
    user_id: store.userId,
    request_type: store.requestType,
    provider: provider.label ?? provider.name,
    model: provider.model,
    prompt_tokens: usage?.prompt_tokens ?? 0,
    completion_tokens: usage?.completion_tokens ?? 0,
    reasoning_tokens: usage?.completion_tokens_details?.reasoning_tokens ?? 0,
    total_tokens: usage?.total_tokens ?? 0,
    succeeded,
  };

  fetch(`${supabaseUrl}/rest/v1/ai_usage`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      apikey: serviceKey,
      Authorization: `Bearer ${serviceKey}`,
      Prefer: "return=minimal",
    },
    body: JSON.stringify(row),
  }).catch((error) => console.error("ai_usage insert failed", error));
}

/// The gateway has already verified this token, so the sub claim can be
/// trusted without re-checking the signature here.
function userIdFromRequest(request: Request): string | null {
  try {
    const header = request.headers.get("Authorization") ?? "";
    const token = header.replace(/^Bearer\s+/i, "");
    const payload = token.split(".")[1];
    if (!payload) return null;
    const json = JSON.parse(
      atob(payload.replace(/-/g, "+").replace(/_/g, "/")),
    );
    return typeof json.sub === "string" ? json.sub : null;
  } catch (_) {
    return null;
  }
}

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const providers = getEnabledProviders();
    if (providers.length === 0) {
      return jsonResponse(
        {
          error:
            "No Atom AI provider is enabled. Enable QWEN_FLASH_ENABLED or OPENAI_ENABLED and set the matching API key.",
        },
        500,
      );
    }

    const body = (await request.json()) as AtomAiRequest;

    return await requestContext.run(
      { requestType: body.type ?? "unknown", userId: userIdFromRequest(request) },
      async () => {
    if (body.type === "food_scan") {
      const parsed = await runWithProviders(
        providers,
        (provider) => handleFoodScan(body, provider),
      );
      return jsonResponse(parsed);
    }

    if (body.type === "meal_plan_review") {
      const result = await runWithProviders(
        providers,
        (provider) => generateMealPlanReview(body, provider),
      );
      return jsonResponse({ result });
    }

    if (body.type === "meal_plan_check") {
      const parsed = await runWithProviders(
        providers,
        (provider) => handleMealPlanCheck(body, provider),
      );
      return jsonResponse(parsed);
    }

    if (body.type === "meal_plan_week_check") {
      const parsed = await runWithProviders(
        providers,
        (provider) => handleMealPlanWeekCheck(body, provider),
      );
      return jsonResponse(parsed);
    }

    if (body.type === "routine_plan_review") {
      const result = await runWithProviders(
        providers,
        (provider) => generateRoutinePlanReview(body, provider),
      );
      return jsonResponse({ result });
    }

    if (body.type === "emotion_support") {
      const result = await runWithProviders(
        providers,
        (provider) => generateEmotionSupport(body, provider),
      );
      return jsonResponse({ result });
    }

    const details = await runWithProviders(
      providers,
      (provider) => generateStructuredInsight(body, provider),
    );
    return jsonResponse({
      result: details.atom_ai_says,
      details,
    });
      },
    );
  } catch (error) {
    const message =
      error instanceof Error ? error.message : "Unexpected Atom AI error.";
    return jsonResponse({ error: message }, 500);
  }
});

function getEnabledProviders(): AiProvider[] {
  const providers: AiProvider[] = [];

  if (envFlag("QWEN_FLASH_ENABLED")) {
    const apiKey = Deno.env.get("QWEN_API_KEY") ??
      Deno.env.get("DASHSCOPE_API_KEY");
    if (apiKey) {
      providers.push({
        name: "qwen",
        label: "qwen-free",
        apiKey,
        model: Deno.env.get("QWEN_MODEL") ?? "qwen3.7-flash",
        baseUrl: normalizeBaseUrl(
          Deno.env.get("QWEN_BASE_URL") ??
            "https://dashscope-intl.aliyuncs.com/compatible-mode/v1",
        ),
      });
    }
  }

  // Second Qwen account, on pay-as-you-go, tried only after the free-quota
  // one above has failed. Keeping both means the granted free tokens get used
  // up before any billing starts, and the switch to paid happens by itself
  // when they run out — no key swap at an awkward moment, and no window where
  // users see errors. Once the free quota is gone for good, the first block
  // can simply be removed.
  const paidQwenKey = Deno.env.get("QWEN_PAID_API_KEY");
  if (paidQwenKey) {
    providers.push({
      name: "qwen",
      label: "qwen-paid",
      apiKey: paidQwenKey,
      model: Deno.env.get("QWEN_PAID_MODEL") ??
        Deno.env.get("QWEN_MODEL") ?? "qwen3.7-flash",
      baseUrl: normalizeBaseUrl(
        Deno.env.get("QWEN_PAID_BASE_URL") ??
          Deno.env.get("QWEN_BASE_URL") ??
          "https://dashscope-intl.aliyuncs.com/compatible-mode/v1",
      ),
    });
  }

  if (envFlag("OPENAI_ENABLED", true)) {
    const apiKey = Deno.env.get("OPENAI_API_KEY");
    if (apiKey) {
      providers.push({
        name: "openai",
        apiKey,
        model: Deno.env.get("OPENAI_MODEL") ?? "gpt-4.1-mini",
      });
    }
  }

  return providers;
}

function normalizeBaseUrl(value: string): string {
  return value.trim().replace(/\/+$/, "");
}

function envFlag(name: string, defaultValue = false): boolean {
  const raw = Deno.env.get(name);
  if (raw == null || raw.trim() === "") {
    return defaultValue;
  }
  return ["1", "true", "yes", "on", "enabled"].includes(raw.trim().toLowerCase());
}

async function runWithProviders<T>(
  providers: AiProvider[],
  task: (provider: AiProvider) => Promise<T>,
): Promise<T> {
  let lastError: unknown;
  for (const provider of providers) {
    try {
      return await task(provider);
    } catch (error) {
      lastError = error;
      console.error(`Atom AI provider ${provider.name} failed`, error);
    }
  }

  const message =
    lastError instanceof Error ? lastError.message : "All Atom AI providers failed.";
  throw new Error(message);
}

async function generateStructuredInsight(
  body: Exclude<
    AtomAiRequest,
    {
      type:
        | "food_scan"
        | "meal_plan_review"
        | "routine_plan_review"
        | "emotion_support";
    }
  >,
  provider: AiProvider,
): Promise<StructuredInsight> {
  const rawText = provider.name === "qwen"
    ? await callQwenChat({
        provider,
        developerPrompt,
        userPrompt: buildUserPrompt(body),
        imageUrl: body.type === "food_entry" ? body.entry?.image_url : null,
        maxTokens: insightMaxTokens(body.type),
      })
    : await callOpenAiResponses({
        provider,
        input: buildOpenAiInput(body),
        maxOutputTokens: insightMaxTokens(body.type),
      });

  return parseStructuredInsight(rawText);
}

async function generateMealPlanReview(
  body: Extract<AtomAiRequest, { type: "meal_plan_review" }>,
  provider: AiProvider,
): Promise<string> {
  const prompt = buildMealPlanReviewPrompt(body);
  const rawText = provider.name === "qwen"
    ? await callQwenChat({
        provider,
        developerPrompt:
          "You are Atom AI for IMHealthee. Review meal plans for general wellness tracking only. Do not diagnose. Be careful with pregnancy, diabetes, hypertension, kidney disease, eating disorders, or medical conditions and recommend consulting a clinician. Return plain text, not JSON.",
        userPrompt: prompt,
        maxTokens: 620,
        responseFormatJson: false,
      })
    : await callOpenAiResponses({
        provider,
        maxOutputTokens: 620,
        input: [
          {
            role: "developer",
            content: [
              {
                type: "input_text",
                text:
                  "You are Atom AI for IMHealthee. Review meal plans for general wellness tracking only. Do not diagnose. Be careful with pregnancy, diabetes, hypertension, kidney disease, eating disorders, or medical conditions and recommend consulting a clinician. Return plain text, not JSON.",
              },
            ],
          },
          {
            role: "user",
            content: [{ type: "input_text", text: prompt }],
          },
        ],
      });
  return rawText.trim();
}

async function generateRoutinePlanReview(
  body: Extract<AtomAiRequest, { type: "routine_plan_review" }>,
  provider: AiProvider,
): Promise<string> {
  const prompt = buildRoutinePlanReviewPrompt(body);
  const developerText =
    "You are Atom AI for IMHealthee. Help users design realistic daily routines for general wellness, productivity, sleep consistency, meals, study, and rest. Do not diagnose or provide medical treatment. If the routine involves pregnancy, medical conditions, severe sleep problems, mental health concerns, or medications, recommend consulting a qualified clinician. Return plain text, not JSON.";
  const rawText = provider.name === "qwen"
    ? await callQwenChat({
        provider,
        developerPrompt: developerText,
        userPrompt: prompt,
        maxTokens: 760,
        responseFormatJson: false,
      })
    : await callOpenAiResponses({
        provider,
        maxOutputTokens: 760,
        input: [
          {
            role: "developer",
            content: [{ type: "input_text", text: developerText }],
          },
          {
            role: "user",
            content: [{ type: "input_text", text: prompt }],
          },
        ],
      });
  return rawText.trim();
}

async function generateEmotionSupport(
  body: Extract<AtomAiRequest, { type: "emotion_support" }>,
  provider: AiProvider,
): Promise<string> {
  const prompt = buildEmotionSupportPrompt(body);
  const developerText = [
    "You are Atom AI for IMHealthee. Provide warm, practical emotional wellness support.",
    "You are not a therapist and must not diagnose, label, or claim to treat any mental health condition.",
    // Safety first, and it must win over everything below: someone in crisis
    // needs a person, not a list of self-care suggestions.
    "SAFETY OVERRIDE: if the user mentions self-harm, suicide, abuse, immediate danger, or being unable to stay safe, drop all other guidance. Tell them directly to contact emergency services or a trusted person right now, keep it short, warm and specific, and do not give a list of coping tips instead.",
    "Also soften into that mode when the intensity is 9 or 10 and the reason sounds hopeless: acknowledge how heavy it is, encourage them to tell one real person today, and mention that speaking to a doctor or counsellor is a reasonable step. Do not pile on tasks.",
    "For everything else, answer in four short parts with no headings and no numbered list: first one or two sentences that name what they are feeling and make it feel reasonable; then two or three concrete things they could actually do about this specific emotion; then a short part on how food, drink, movement and sleep can help with THIS emotion; then one closing line of encouragement.",
    "The food, movement and sleep part is required and must never be dropped — this is a health app, and how someone eats, moves and sleeps is part of how they feel. But it comes after the emotion-specific advice, never before it, and it must be tied to this emotion rather than generic advice to drink water.",
    // The whole point of this change: generic comfort helps far less than a
    // specific next action the person can picture themselves doing.
    "The suggestions must be concrete enough to picture. Never say only 'reach out to people' or 'stay positive'. At least one suggestion must be small enough to do within the next hour.",
    "Match both the actions and the food/movement/sleep guidance to the emotion:",
    "- Lonely or isolated: reconnecting with people. Suggest messaging or calling someone specific from their own life — a parent, sibling, cousin, old friend, a colleague from work, or their children — and going somewhere other people are, such as a walk outside, the market, a mosque or place of worship, a park, or sitting with family instead of alone in a room. Over time, suggest one repeating way to meet people, like a regular walk, a class, a sport, or volunteering. For food, make it social: eating a meal with family or a friend instead of alone at a desk, or cooking something for someone. Walking outdoors doubles as movement and as being among people.",
    "- Sad or low: one small activity that gets them moving or out of the room, rather than big life advice. Doing one tiny task, stepping outside, sunlight, a shower, or a short walk. For food, warn gently about skipping meals and about sugar swings that deepen a low mood, and suggest regular simple meals with some protein. Sunlight and a short daily walk help mood directly. Protecting sleep timing matters more than sleep length here.",
    "- Anxious or worried: slowing the body first — slow breathing, grounding by naming things they can see and touch, putting the worry on paper, reducing input such as phone or news, and separating what they can control from what they cannot. For food, mention cutting back tea, coffee and energy drinks, since caffeine copies the feeling of anxiety, and eating something rather than running on an empty stomach. Gentle movement such as walking or stretching burns off the restlessness better than sitting still.",
    "- Angry or frustrated: stepping away before responding, physical release such as a walk or exercise, and returning to the issue later. Harder physical activity genuinely helps here. Mention water and a proper meal, since hunger and dehydration shorten anyone's temper, and caution against using food or heavy late eating to settle the feeling.",
    "- Stressed or overwhelmed: breaking it into pieces and picking only the next single step, and being clear about what can wait. For food, mention that skipped meals and constant caffeine make stress worse, and suggest one proper meal away from the screen. A short walk between tasks resets more than pushing through does. Guard the sleep window, because stress eats it first.",
    "- Grieving: do not try to fix it. Allow the feeling, encourage being around people who knew the person, and discourage rushing to feel normal. On food, keep it very gentle: appetite often disappears, so suggest small, easy meals and staying hydrated rather than eating properly, and let others cook or bring food.",
    "- Tired or unmotivated: sleep, food, hydration and routine first, before anything about willpower. Ask about sleep timing, meals actually eaten, water, and whether they have moved at all today. A short walk raises energy more reliably than rest does. Mention that heavy or very sugary meals deepen the slump.",
    "Offer relationships as options, never assumptions — say 'a parent, a sibling, a friend or someone from work' rather than naming who they should have. Some people are estranged, bereaved, or hurt by the very person you might name.",
    "Suggest things that fit an ordinary life with family, neighbours and community nearby. Do not default to advice that assumes living alone in a Western city.",
    "Keep the whole reply under about 160 words. Warm and plain, not clinical, and never preachy.",
    "Return plain text, not JSON.",
  ].join(" ");
  const rawText = provider.name === "qwen"
    ? await callQwenChat({
        provider,
        developerPrompt: developerText,
        userPrompt: prompt,
        maxTokens: 640,
        responseFormatJson: false,
      })
    : await callOpenAiResponses({
        provider,
        maxOutputTokens: 640,
        input: [
          {
            role: "developer",
            content: [{ type: "input_text", text: developerText }],
          },
          {
            role: "user",
            content: [{ type: "input_text", text: prompt }],
          },
        ],
      });
  return rawText.trim();
}

function insightMaxTokens(type: AtomAiRequest["type"]): number {
  if (type === "daily_summary") {
    // healthy_or_not_reason now carries the entire insight (macro
    // breakdown, food/drink judgment, timing, alternatives, and benefits)
    // in one field instead of being split across three, so it needs more
    // room than before.
    return 1500;
  }
  if (type === "diet_review") {
    // A whole-week review carrying the full consultation in one field.
    return 1800;
  }
  if (type === "comparison") {
    return 640;
  }
  return 360;
}

function buildOpenAiInput(body: AtomAiRequest) {
  const userText = buildUserPrompt(body);

  const content: Array<Record<string, unknown>> = [
    { type: "input_text", text: userText },
  ];

  if (body.type === "food_entry") {
    const imageUrl = body.entry?.image_url?.trim();
    if (imageUrl && /^https?:\/\//i.test(imageUrl)) {
      content.push({
        type: "input_image",
        image_url: imageUrl,
      });
    }
  }

  return [
    {
      role: "developer",
      content: [{ type: "input_text", text: developerPrompt }],
    },
    {
      role: "user",
      content,
    },
  ];
}

function buildUserPrompt(body: AtomAiRequest): string {
  if (body.type === "food_entry") {
    const text = normalizeText(body.entry?.text);
    const hasImage = body.entry?.has_image ? "yes" : "no";
    const entryType = normalizeText(body.entry?.entry_type) || "food";
    const drinkName = normalizeText(body.entry?.drink_name);
    const drinkAmount = body.entry?.drink_amount_ml
      ? `${body.entry.drink_amount_ml} ml`
      : "";
    const drinkTags = (body.entry?.drink_tags ?? []).join(", ");
    const drinkNote = normalizeText(body.entry?.drink_note);
    const nutritionLines = nutritionContextLines(
      body.nutrition_targets,
      body.nutrition_actuals,
    );
    return [
      "Analyze this single food or drink log.",
      `Entry type: ${entryType}.`,
      `Description: ${text || "No written description provided."}`,
      drinkName ? `Drink name: ${drinkName}.` : "",
      drinkAmount ? `Drink amount: ${drinkAmount}.` : "",
      drinkTags ? `Drink tags: ${drinkTags}.` : "",
      drinkNote
        ? `User note (apply this to the estimate, e.g. adjust sugar/calories accordingly): ${drinkNote}.`
        : "",
      `Image attached: ${hasImage}.`,
      "The item name may be multilingual, regional, transliterated, or spelled informally.",
      "For food, decide whether it looks healthy, balanced, unhealthy, light, or heavier.",
      "For drinks, consider hydration value, caffeine, sugar, dairy, alcohol, and portion amount.",
      "Give an estimated calorie range, a short reason, one practical suggestion, and a short supportive summary.",
      ...nutritionLines,
      "If the item name is ambiguous, explain that the estimate is based on the most common preparation.",
    ].filter((line) => line !== "").join("\n");
  }

  if (body.type === "daily_summary") {
    const entries = (body.entries ?? [])
      .map((entry, index) => {
        const text = normalizeText(entry.text);
        const hasImage = entry.has_image ? "photo" : "text";
        const entryType = normalizeText(entry.entry_type) || "food";
        const drinkAmount = entry.drink_amount_ml
          ? `, ${entry.drink_amount_ml} ml`
          : "";
        const drinkTags = (entry.drink_tags ?? []).length > 0
          ? `, tags: ${(entry.drink_tags ?? []).join(", ")}`
          : "";
        const time = entry.created_at
          ? `, time: ${entry.created_at}`
          : "";
        const macros = typeof entry.estimated_calories_kcal === "number"
          ? `, saved macros: ${entry.estimated_calories_kcal} kcal, protein ${
            entry.estimated_protein_g ?? "unknown"
          } g, carbs ${entry.estimated_carbs_g ?? "unknown"} g, fat ${
            entry.estimated_fat_g ?? "unknown"
          } g`
          : "";
        return `${index + 1}. [${entryType}] ${
          text || "No item description"
        } (${hasImage}${time}${drinkAmount}${drinkTags}${macros})`;
      })
      .join("\n");
    const nutritionLines = nutritionContextLines(
      body.nutrition_targets,
      body.nutrition_actuals,
    );

    return [
      "Analyze this day's food and drink logs.",
      `Date: ${body.date ?? "Unknown"}`,
      `Total logs provided: ${(body.entries ?? []).length}. You must consider every numbered log below.`,
      `Entries:\n${entries || "No food or drink logs were provided."}`,
      ...nutritionLines,
      "Some food or drink names may be multilingual, regional, transliterated, or spelled informally.",
      "First, compare each of calories, carbs, and fat in nutrition_actuals against nutrition_targets and work out the percent over or under target for each. A day where calories and/or carbs are roughly 20% or more above target is Heavier or Unhealthy for health_label, not Looks healthy or Balanced, even if the individual foods sound ordinary.",
      "Count meals separately from drinks. If fewer than 3 meals are logged, note that at least 3 meals should be logged for a complete day review.",
      "Each entry above includes its logged time. Pay attention to meal timing: a meal logged late at night (roughly 11pm-5am) is close to typical sleep hours and can affect digestion and sleep quality; a first meal of the day logged after about 11am is a late start that can leave someone low on energy; a gap of 5+ hours between two meals is long enough to risk a blood sugar dip and overeating at the next meal. Only mention a timing pattern that actually appears in the logged times — never invent one.",
      "healthy_or_not_reason is the ONLY field shown to the user in the app — the whole insight lives here now, so it must be one complete, flowing consultation, written like a caring, knowledgeable nutritionist explaining things simply to a patient who has never studied nutrition (plain words, short sentences, warm and encouraging but still honest, the way it would sound if the patient just told you everything they ate today and you were talking them through it). Cover all of the following, woven together as natural prose — not a rigid checklist with headers:\n1. The required-vs-actual picture: calories, protein, carbs, fat, and water, and which macro(s) pushed the day over or left it under target, by roughly how much.\n2. Go through what was actually eaten and drunk and say plainly which choices were good, which were less ideal, and the simple everyday reason why (e.g. 'the dal is a great plant protein and fiber source' or 'the fries and white rice added a lot of refined carbs and fried fat today'). Cover drinks the same way — hydration, caffeine, sugar, dairy, alcohol.\n3. Any meal-timing pattern worth noting, explained in plain terms, only if one genuinely appears in the logged times.\n4. For anything that was NOT a good choice: say specifically what to do INSTEAD next time — a concrete swap, portion change, or timing adjustment, never vague advice — and briefly explain what continuing that pattern regularly (not just today) could lead to, like steadier energy vs. energy crashes, weight management, sleep quality, or blood sugar swings. Stay realistic and supportive, never alarmist — this is about a repeated pattern, not a single day.\n5. For anything that WAS a good choice: say specifically why it helped (e.g. 'the grilled chicken and salad gave steady energy without excess fat') so the user knows exactly what to keep repeating.\nIf the whole day genuinely looked good, say so plainly and clearly state what to keep doing — don't invent problems that aren't there. Make it specific to today's actual logs and numbers, never generic filler advice.",
      "suggestion and atom_ai_says are kept only for backward compatibility and are never shown to the user — for both, write exactly one short plain sentence restating the single most important takeaway from healthy_or_not_reason.",
    ].join("\n");
  }

  if (body.type === "diet_review") {
    const entries = (body.entries ?? [])
      .map((entry, index) => {
        const text = normalizeText(entry.text);
        const entryType = normalizeText(entry.entry_type) || "food";
        const drinkAmount = entry.drink_amount_ml
          ? `, ${entry.drink_amount_ml} ml`
          : "";
        const time = entry.created_at ? `, ${entry.created_at}` : "";
        const macros = typeof entry.estimated_calories_kcal === "number"
          ? `, ${entry.estimated_calories_kcal} kcal, P ${
            entry.estimated_protein_g ?? "?"
          } g, C ${entry.estimated_carbs_g ?? "?"} g, F ${
            entry.estimated_fat_g ?? "?"
          } g`
          : "";
        return `${index + 1}. [${entryType}] ${
          text || "No item description"
        } (${time}${drinkAmount}${macros})`;
      })
      .join("\n");

    const priorReviews = (body.previous_reviews ?? [])
      .map((review, index) => {
        const date = normalizeText(review.date);
        const summary = normalizeText(review.summary);
        if (!summary) return "";
        return `${index + 1}. ${date ? `(${date}) ` : ""}${summary}`;
      })
      .filter((line) => line !== "")
      .join("\n");

    const nutritionLines = nutritionContextLines(
      body.nutrition_targets,
      body.nutrition_actuals,
    );

    return [
      `Review this user's overall eating pattern across ${
        body.day_count ?? 7
      } days (${body.period_label ?? "recent days"}).`,
      `All food and drink logs in that window:\n${
        entries || "No food or drink logs were provided."
      }`,
      ...nutritionLines,
      "The nutrition numbers above are daily targets alongside the totals across this whole window — divide the totals by the number of days when you talk about a typical day, and be clear you are describing an average day, not one day.",
      "Some food or drink names may be multilingual, regional, transliterated, or spelled informally.",
      priorReviews
        ? `Your previous diet reviews for this user, newest first:\n${priorReviews}\nThis is a continuing conversation: open by referring back to what you told them last time, say plainly whether the logs show they actually acted on it (which parts improved, which did not), and then build the new guidance on top of that instead of repeating the same advice from scratch.`
        : "This is your first diet review for this user, so introduce the pattern you're seeing from scratch and set a clear starting point they can be measured against next time.",
      "healthy_or_not_reason is the ONLY field shown to the user in the app — the entire review lives there, so write it as one complete, flowing consultation from a caring, knowledgeable nutritionist who has just looked over this person's whole week of eating (plain words, short sentences, warm and encouraging but honest). Cover all of the following as natural prose, not a checklist with headers:",
      "1. Name the kind of diet this actually is, in everyday language, based on what they really ate — e.g. carb-heavy and fried-food leaning, protein-light and mostly bread and rice, home-cooked and fairly balanced, high on sugary drinks, very low variety, mostly late-night eating. Point at the specific foods and repeats in the logs that make you say that.",
      "2. Say clearly what is short or missing in this pattern — protein, fiber, vegetables and fruit, water, variety, regular meal timing, whichever genuinely apply — and roughly how far off they are, using the target numbers.",
      "3. Explain how to fill those gaps with real, everyday food they can actually get: name specific foods and simple swaps that fit the cuisine already visible in their logs, and say what a balanced day would look like for them.",
      "4. Be honest about where this leads if the same routine continues for months, in plain terms and without scaring them — for example steady weight gain, low energy and afternoon crashes, poor sleep from late heavy meals, weaker muscle from too little protein, or the strain that constant sugary drinks put on the body over time. Frame it as what the pattern trends toward, not a diagnosis or a prediction about their health.",
      "5. Whatever they are genuinely doing well, name it specifically and explain why it is worth keeping — the actual benefit it gives them — so the good habits get reinforced, not just the problems corrected. If the overall pattern is genuinely healthy, make that the main message, explain exactly why it works, and tell them what to protect as life gets busier.",
      "Never invent foods, numbers, or problems that are not in the logs. If there are too few logs to judge the pattern fairly, say so plainly and tell them what to log to get a real review next time.",
      "suggestion and atom_ai_says are kept only for backward compatibility and are never shown to the user — for both, write exactly one short plain sentence restating the single most important takeaway.",
      "health_label must describe the overall pattern for this window using exactly one of: Looks healthy, Balanced, Heavier, Unhealthy, or Light. Work it out from the numbers, not from a general impression, and make sure it agrees with what you wrote in healthy_or_not_reason — never label a week Balanced or Looks healthy while describing it as carb-heavy, snack-driven, fried, late-night, or short on protein.",
      "Decide health_label like this, comparing the window totals against the daily target multiplied by the number of days: (a) if calories, carbs, or fat is 20% or more ABOVE the period target, use Heavier, or Unhealthy when two or more are over or the logs are dominated by fried food, sweets, biscuits, chips, or sugary drinks; (b) if protein is 25% or more BELOW the period target, or water is 40% or more BELOW it, the week is NOT Balanced and NOT Looks healthy — use Unhealthy when the shortfall is severe (protein under 60% of target, or water under 40% of it) and Heavier or Light otherwise, whichever the rest of the numbers support; (c) if calories are 25% or more BELOW the period target, use Light; (d) use Balanced only when every macro including protein is within about 20% of its period target and water is at least 60% of target; (e) reserve Looks healthy for a week that is within those ranges AND shows genuinely good choices — regular vegetables, fruit, and lean protein, without a dominant pattern of fried food, sweets, or late-night eating.",
      "estimated_calories, estimated_protein, estimated_carbs and estimated_fat must describe a typical DAY in this window (the window totals divided by the number of days), not the window total.",
    ].join("\n");
  }

  const currentEntries = (body.current_entries ?? [])
    .map((entry, index) => {
      const text = normalizeText(entry.text);
      const entryType = normalizeText(entry.entry_type) || "food";
      const drinkAmount = entry.drink_amount_ml
        ? `, ${entry.drink_amount_ml} ml`
        : "";
      const drinkTags = (entry.drink_tags ?? []).length > 0
        ? `, tags: ${(entry.drink_tags ?? []).join(", ")}`
        : "";
      return `${index + 1}. [${entryType}] ${
        text || "No item description"
      }${drinkAmount}${drinkTags}`;
    })
    .join("\n");
  const previousEntries = (body.previous_entries ?? [])
    .map((entry, index) => {
      const text = normalizeText(entry.text);
      const entryType = normalizeText(entry.entry_type) || "food";
      const drinkAmount = entry.drink_amount_ml
        ? `, ${entry.drink_amount_ml} ml`
        : "";
      const drinkTags = (entry.drink_tags ?? []).length > 0
        ? `, tags: ${(entry.drink_tags ?? []).join(", ")}`
        : "";
      return `${index + 1}. [${entryType}] ${
        text || "No item description"
      }${drinkAmount}${drinkTags}`;
    })
    .join("\n");
  const currentNutritionLines = nutritionContextLines(
    body.current_nutrition_targets,
    body.current_nutrition_actuals,
    "Current",
  );
  const previousNutritionLines = nutritionContextLines(
    body.previous_nutrition_targets,
    body.previous_nutrition_actuals,
    "Previous",
  );

  return [
    "Compare these two food and drink log periods.",
    `Current period label: ${body.current_label ?? "Current period"}`,
    `Previous period label: ${body.previous_label ?? "Previous period"}`,
    `Current period entries:\n${currentEntries || "No current entries."}`,
    `Previous period entries:\n${previousEntries || "No previous entries."}`,
    ...currentNutritionLines,
    ...previousNutritionLines,
    "Food and drink names may be multilingual, regional, transliterated, or spelled informally.",
    "Judge the current period overall, compare calories, protein, carbs, fat, water, meal count, and drink quality trends, explain what changed, and give one practical suggestion.",
    "Use the exact period labels in your explanation, for example 'In Year 2025...' or 'During May 2026...'.",
    "For the structured fields, make health_label describe the current period only, and use atom_ai_says to clearly compare the current period against the previous one.",
  ].join("\n");
}

function buildMealPlanReviewPrompt(
  body: Extract<AtomAiRequest, { type: "meal_plan_review" }>,
): string {
  const hasAdherenceData = (body.items ?? []).some(
    (item) => normalizeText(item.status) !== "",
  );
  const currentTime = normalizeText(body.current_time);

  const items = (body.items ?? [])
    .map((item, index) => {
      const mealType = normalizeText(item.meal_type) || "Meal";
      const time = normalizeText(item.time) || "No time";
      const description = normalizeText(item.description) || "No details";
      const status = normalizeText(item.status);
      const statusText = status ? ` [today: ${status}]` : "";
      return `${index + 1}. ${time} - ${mealType}: ${description}${statusText}`;
    })
    .join("\n");

  const lines = [
    "Review this meal plan against the user's purpose.",
    `Purpose: ${normalizeText(body.purpose) || "General healthy diet"}`,
    `User notes: ${normalizeText(body.notes) || "None"}`,
    `Meal plan:\n${items || "No meals were provided."}`,
  ];

  if (hasAdherenceData) {
    lines.push(
      currentTime ? `The current local time right now is ${currentTime}.` : "",
      "Each meal above is tagged with today's status: followed, skipped, or pending.",
      "Focus this review on TODAY specifically. Judge whether the user is on track so far today based on what they have followed vs skipped so far.",
      "Compare each meal's scheduled time against the current time: if a meal's time has already passed and it is still marked pending, treat it as likely missed and say so plainly. If a meal's time has not arrived yet, describe it as upcoming, not missed.",
      "Give a clear verdict on whether today looks healthy so far, and what the user should do for the remaining meals of the day.",
    );
  } else {
    lines.push(
      "Tell whether the plan supports the purpose or not.",
      "Mention likely strengths, missing nutrients or timing problems, and practical improvements.",
    );
  }

  lines.push(
    "Pay close attention to the timing of each meal. If a scheduled time looks unhealthy or poorly placed (too close to another meal, unusually early or late for that meal type, long uneaten gaps, or eating close to bedtime), call it out explicitly and propose a specific better time (e.g. 'move lunch from 15:30 to 13:00').",
    "If pregnancy or a medical condition is involved, clearly say the plan should be reviewed with a qualified doctor or dietitian.",
    "Keep the response clear with short sections: Verdict, What looks good, What to improve, Suggested edits.",
    "In 'Suggested edits', list concrete, actionable changes only (specific times to change, meals to add, meals to remove or merge). Do not repeat generic advice there.",
  );

  return lines.filter((line) => line !== "").join("\n");
}

function buildRoutinePlanReviewPrompt(
  body: Extract<AtomAiRequest, { type: "routine_plan_review" }>,
): string {
  const items = (body.items ?? [])
    .map((item, index) => {
      const activityType = normalizeText(item.activity_type) || "Activity";
      const title = normalizeText(item.title) || activityType;
      const time = normalizeText(item.time) || "No time";
      const notes = normalizeText(item.notes);
      return `${index + 1}. ${time} - ${activityType}: ${title}${
        notes ? ` (${notes})` : ""
      }`;
    })
    .join("\n");

  return [
    "Review or generate a routine plan for the user.",
    `Routine mode: ${normalizeText(body.mode) || "Normal routine"}`,
    `User context:\n${normalizeText(body.context) || "No context provided."}`,
    `Existing routine items:\n${items || "No routine items were provided."}`,
    "If existing routine items are provided, tell whether they fit the user's context and what should be improved.",
    "Always consider an ideal morning routine and night routine when generating the schedule.",
    "For the morning routine, include brushing teeth when requested, and include optional grooming such as shaving, legs shaving, and skin care only when the user context/preferences say yes.",
    "For the night routine, include wind-down, hygiene, skin care if requested, screen reduction, and sleep preparation.",
    "If details are enough, suggest a practical editable routine with times for wake up, morning routine, sleep, night routine, work/study, meals, movement, reading or focused work, and rest.",
    "For weekend, holiday, exam, travel, recovery, or night shift modes, adapt the routine to that mode.",
    "Keep it realistic, gentle, and flexible. Avoid making the user feel judged.",
    "Use short sections: Verdict, Suggested routine, What to adjust, Reminder ideas.",
  ].join("\n");
}

function buildEmotionSupportPrompt(
  body: Extract<AtomAiRequest, { type: "emotion_support" }>,
): string {
  return [
    "Support this emotion check-in.",
    `Emotion: ${normalizeText(body.emotion) || "Not specified"}`,
    `Intensity: ${
      typeof body.intensity === "number" ? body.intensity : "unknown"
    }/10`,
    `Reason: ${normalizeText(body.reason) || "No reason was provided."}`,
    "If a reason is provided, make the advice specific to that reason. If no reason is provided, give gentle general guidance for the emotion.",
    // Previously this hardcoded "Food and hydration" and "Routine reset" as
    // sections for every emotion, so someone reporting loneliness was told to
    // drink water before anything about people. What helps depends on the
    // emotion, so the shape is left to the guidance in the developer prompt.
    "Write it as flowing short paragraphs with no headings, no section titles and no numbered list.",
    "Choose the suggestions that actually fit this emotion. Only mention food, hydration or sleep when they are genuinely relevant to it.",
    "Keep the response warm, concise, and practical. Avoid sounding clinical or judgmental.",
  ].join("\n");
}

function nutritionContextLines(
  targets?: NutritionTargetsPayload,
  actuals?: NutritionActualsPayload,
  label = "Daily",
): string[] {
  const lines: string[] = [];
  if (targets) {
    lines.push(
      `${label} required targets: calories ${numberText(targets.calories_kcal)} kcal, protein ${numberText(targets.protein_g)} g, carbs ${numberText(targets.carbs_g)} g, fat ${numberText(targets.fat_g)} g, water ${numberText(targets.water_ml)} ml, age ${numberText(targets.age)}.`,
    );
  }
  if (actuals) {
    lines.push(
      `${label} actual logged totals: calories ${numberText(actuals.calories_kcal)} kcal, protein ${numberText(actuals.protein_g)} g, carbs ${numberText(actuals.carbs_g)} g, fat ${numberText(actuals.fat_g)} g, water ${numberText(actuals.water_ml)} ml, meals ${numberText(actuals.meal_count)}, drinks ${numberText(actuals.drink_count)}.`,
    );
  }
  return lines;
}

function numberText(value?: number): string {
  return typeof value === "number" && Number.isFinite(value)
    ? `${Math.round(value)}`
    : "unknown";
}

async function handleFoodScan(
  body: Extract<AtomAiRequest, { type: "food_scan" }>,
  provider: AiProvider,
): Promise<FoodScanResponse> {
  const imageUrl = body.image_url?.trim();
  if (!imageUrl || !/^https?:\/\//i.test(imageUrl)) {
    throw new Error("A valid image_url is required for food_scan.");
  }

  const hint = body.food_hint?.trim();
  const userPrompt = hint
    ? `The user says this food is: "${hint}". Trust that description over your own identification — set detected_food from it. Still use the image to judge the portion, and estimate nutrition for that food at the visible amount.`
    : "Identify the food in this image. If there is no visible food, say so in the JSON.";

  const rawText = provider.name === "qwen"
    ? await callQwenChat({
        provider,
        developerPrompt: foodScanDeveloperPrompt,
        userPrompt,
        imageUrl,
        maxTokens: 320,
        enableThinking: false,
      })
    : await callOpenAiFoodScan(provider, imageUrl, userPrompt);

  return parseFoodScan(rawText);
}

async function callOpenAiResponses({
  provider,
  input,
  maxOutputTokens,
}: {
  provider: AiProvider;
  input: Array<Record<string, unknown>>;
  maxOutputTokens: number;
}): Promise<string> {
  const aiResponse = await fetch("https://api.openai.com/v1/responses", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${provider.apiKey}`,
    },
    body: JSON.stringify({
      model: provider.model,
      input,
      max_output_tokens: maxOutputTokens,
    }),
  });

  const data = await aiResponse.json();
  // Recorded before the ok-check: a failed call can still have burned tokens,
  // and a provider that fails often is exactly what this table should reveal.
  recordUsage(provider, data?.usage as TokenUsage | undefined, aiResponse.ok);
  if (!aiResponse.ok) {
    throw new Error(providerErrorMessage(data, "OpenAI request failed."));
  }

  const rawText = extractOpenAiOutputText(data);
  if (!rawText) {
    throw new Error("OpenAI returned an empty response.");
  }
  return rawText;
}

async function callOpenAiFoodScan(
  provider: AiProvider,
  imageUrl: string,
  userPrompt: string,
): Promise<string> {
  return callOpenAiResponses({
    provider,
    maxOutputTokens: 320,
    input: [
      {
        role: "developer",
        content: [{ type: "input_text", text: foodScanDeveloperPrompt }],
      },
      {
        role: "user",
        content: [
          {
            type: "input_text",
            text: userPrompt,
          },
          {
            type: "input_image",
            image_url: imageUrl,
          },
        ],
      },
    ],
  });
}

async function callQwenChat({
  provider,
  developerPrompt,
  userPrompt,
  imageUrl,
  maxTokens,
  responseFormatJson = true,
  // Qwen "thinks" before answering and bills every one of those hidden
  // tokens. On an extraction task it is pure cost: a food scan measured at
  // 3,338 tokens with thinking on and 374 with it off — nine times cheaper —
  // and the output was cleaner too, arriving as plain JSON instead of being
  // wrapped in a markdown fence. Left on by default, because the reviews and
  // insights are genuine reasoning work where it earns its cost.
  enableThinking = true,
}: {
  provider: AiProvider;
  developerPrompt: string;
  userPrompt: string;
  imageUrl?: string | null;
  maxTokens: number;
  responseFormatJson?: boolean;
  enableThinking?: boolean;
}): Promise<string> {
  const userContent: Array<Record<string, unknown>> = [
    { type: "text", text: userPrompt },
  ];
  if (imageUrl && /^https?:\/\//i.test(imageUrl)) {
    userContent.push({
      type: "image_url",
      image_url: { url: imageUrl },
    });
  }

  const baseUrl =
    provider.baseUrl ?? "https://dashscope-intl.aliyuncs.com/compatible-mode/v1";
  const aiResponse = await fetch(`${baseUrl}/chat/completions`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${provider.apiKey}`,
    },
    body: JSON.stringify({
      model: provider.model,
      messages: [
        { role: "system", content: developerPrompt },
        { role: "user", content: userContent },
      ],
      max_tokens: maxTokens,
      ...(enableThinking ? {} : { enable_thinking: false }),
      ...(responseFormatJson
        ? { response_format: { type: "json_object" } }
        : {}),
    }),
  });

  const data = await aiResponse.json();
  recordUsage(provider, data?.usage as TokenUsage | undefined, aiResponse.ok);
  if (!aiResponse.ok) {
    throw new Error(providerErrorMessage(data, "Qwen request failed."));
  }

  const rawText = extractChatCompletionText(data);
  if (!rawText) {
    throw new Error("Qwen returned an empty response.");
  }
  return rawText;
}

function providerErrorMessage(
  data: Record<string, unknown>,
  fallback: string,
): string {
  const error = data.error;
  if (
    error &&
    typeof error === "object" &&
    typeof (error as { message?: unknown }).message === "string"
  ) {
    return (error as { message: string }).message;
  }
  return fallback;
}

function extractChatCompletionText(data: Record<string, unknown>): string | null {
  const choices = Array.isArray(data.choices) ? data.choices : [];
  const first = choices[0];
  if (!first || typeof first !== "object") {
    return null;
  }

  const message = (first as { message?: unknown }).message;
  if (!message || typeof message !== "object") {
    return null;
  }

  const content = (message as { content?: unknown }).content;
  if (typeof content === "string" && content.trim()) {
    return content.trim();
  }
  if (Array.isArray(content)) {
    const parts = content
      .map((item) =>
        item &&
        typeof item === "object" &&
        typeof (item as { text?: unknown }).text === "string"
          ? (item as { text: string }).text
          : "",
      )
      .filter((text) => text.trim() !== "");
    const joined = parts.join("\n").trim();
    return joined === "" ? null : joined;
  }
  return null;
}

function normalizeText(value?: string | null): string {
  return (value ?? "").trim().replace(/\s+/g, " ");
}

function extractOpenAiOutputText(data: Record<string, unknown>): string | null {
  if (typeof data.output_text === "string" && data.output_text.trim()) {
    return data.output_text.trim();
  }

  const output = Array.isArray(data.output) ? data.output : [];
  const parts: string[] = [];
  for (const item of output) {
    if (
      item &&
      typeof item === "object" &&
      Array.isArray((item as { content?: unknown[] }).content)
    ) {
      for (const content of (item as { content: unknown[] }).content) {
        if (
          content &&
          typeof content === "object" &&
          typeof (content as { text?: unknown }).text === "string"
        ) {
          parts.push((content as { text: string }).text);
        }
      }
    }
  }

  const result = parts.join("\n").trim();
  return result === "" ? null : result;
}

function parseStructuredInsight(raw: string): StructuredInsight {
  const normalized = raw.trim();
  const jsonText = extractJsonObject(normalized);
  const parsed = JSON.parse(jsonText) as Record<string, unknown>;

  const details: StructuredInsight = {
    health_label: stringValue(parsed.health_label),
    healthy_or_not_reason: stringValue(parsed.healthy_or_not_reason),
    suggestion: stringValue(parsed.suggestion),
    estimated_calories: stringValue(parsed.estimated_calories),
    estimated_protein: stringValue(parsed.estimated_protein) || "Estimated",
    estimated_carbs: stringValue(parsed.estimated_carbs) || "Estimated",
    estimated_fat: stringValue(parsed.estimated_fat) || "Estimated",
    atom_ai_says: stringValue(parsed.atom_ai_says),
  };

  if (
    !details.health_label ||
    !details.healthy_or_not_reason ||
    !details.estimated_calories ||
    !details.atom_ai_says
  ) {
    throw new Error("Atom AI returned incomplete structured insight data.");
  }

  return details;
}

async function handleMealPlanCheck(
  body: Extract<AtomAiRequest, { type: "meal_plan_check" }>,
  provider: AiProvider,
): Promise<MealPlanCheckResponse> {
  const prompt = buildMealPlanCheckPrompt(body);
  const rawText = provider.name === "qwen"
    ? await callQwenChat({
      provider,
      developerPrompt: mealPlanCheckDeveloperPrompt,
      userPrompt: prompt,
      imageUrl: null,
      maxTokens: 1800,
    })
    : await callOpenAiResponses({
      provider,
      input: [
        {
          role: "developer",
          content: [{ type: "input_text", text: mealPlanCheckDeveloperPrompt }],
        },
        { role: "user", content: [{ type: "input_text", text: prompt }] },
      ],
      maxOutputTokens: 1800,
    });

  return parseMealPlanCheck(rawText);
}

const mealPlanCheckDeveloperPrompt = [
  "You are Atom AI for a health-tracking app called IMHealthee, reviewing a meal plan the user wrote themselves.",
  "You did not create this plan. Your job is to check it honestly, like a nutritionist reviewing a patient's own plan — respectful of their choices, but straight about what is wrong.",
  "You are intelligent about multilingual, regional and transliterated dish names (Roman Urdu, Urdu, Arabic, French, mixed text) and can infer likely ingredients, cooking style and calorie profile from common preparations.",
  "Return only valid JSON with no markdown, no code fences and no extra text.",
  "Use this exact shape:",
  '{"score":3.5,"potential_score":4.5,"tag":"Low on protein","review":"...","items":[{"id":"...","calories_kcal":420,"protein_g":22,"carbs_g":45,"fat_g":15}]}',
  "Score the plan out of 5 using this fixed rubric so the same plan always scores the same. Start at 5.0 and subtract:",
  "- up to 1.5 for macro coverage: how far a typical day of this plan lands from the user's calorie and protein targets (subtract about 0.5 for each of calories or protein that is 20%+ off, and up to 0.5 more when the gap is severe).",
  "- up to 1.0 for balance: meals dominated by refined carbs or fried food, or missing vegetables and fruit across the day.",
  "- up to 1.0 for protein quality and spread: too little protein, or all of it packed into one meal.",
  "- up to 0.75 for variety: the same dish repeated across most meals or days.",
  "- up to 0.75 for timing: gaps over 5 hours between meals, no breakfast, or a heavy meal scheduled after about 10pm.",
  "Round the final score to one decimal, never below 0 and never above 5.",
  "potential_score is what the plan would realistically score if the user fixed the specific gaps you name in the review. It must be higher than score unless the plan is already 5.0, and must stay within 5.0.",
  "tag is a short chip label of at most 24 characters naming the single biggest issue, or the strength if the plan is good — for example 'Low on protein', 'Carb heavy', 'Well balanced', 'Needs vegetables', 'Late dinners'.",
  "items must contain one entry for every planned meal you were given, using the exact id supplied, with whole-number macro estimates for that meal as planned. Never omit a meal and never invent an id.",
  "review is the full text shown to the user. Write it as a caring, knowledgeable nutritionist talking to someone who has never studied nutrition — plain words, short sentences, honest but encouraging.",
].join(" ");

function buildMealPlanCheckPrompt(
  body: Extract<AtomAiRequest, { type: "meal_plan_check" }>,
): string {
  const items = (body.items ?? [])
    .map((item, index) => {
      const time = normalizeText(item.time);
      const mealType = normalizeText(item.meal_type) || "meal";
      const description = normalizeText(item.description) ||
        "No description given";
      const days = normalizeText(item.days_label);
      return `${index + 1}. id=${item.id ?? ""} [${mealType}]${
        time ? ` at ${time}` : ""
      }${days ? ` (${days})` : ""}: ${description}`;
    })
    .join("\n");

  const targets = body.nutrition_targets;
  const targetLines = targets
    ? [
      `The user's daily targets are ${
        targets.calories_kcal ?? "unknown"
      } kcal, ${targets.protein_g ?? "unknown"} g protein, ${
        targets.carbs_g ?? "unknown"
      } g carbs and ${targets.fat_g ?? "unknown"} g fat.`,
    ]
    : [
      "No daily nutrition targets were provided, so judge the plan on balance, quality and timing alone and say plainly that targets were not available.",
    ];

  return [
    "Check this meal plan that the user wrote themselves.",
    `Plan title: ${normalizeText(body.title) || "Untitled plan"}`,
    `You are checking ONLY the meals planned for ${
      normalizeText(body.day_label) || "this day"
    }. Every meal listed below is on that day — do not talk about a different day, a "typical" day of the week, or meals that are not listed.`,
    `Stated purpose: ${normalizeText(body.purpose) || "Not specified"}`,
    `User notes: ${normalizeText(body.notes) || "None"}`,
    `Planned meals:\n${items || "No meals were provided."}`,
    ...targetLines,
    "First estimate the macros for each planned meal listed above — these go in items. Then add those same per-meal numbers up to get the day's totals.",
    "Any totals you state in review MUST equal the sum of the per-meal numbers you put in items. Add them up carefully and re-check the arithmetic before writing them — the app shows the user the sum of your item estimates, so a total that disagrees with your own items is a visible contradiction.",
    "State whether each of calories, protein, carbs and fat is over or under the daily target, using those summed numbers. Do not say a day falls short on a macro whose sum is above target, or vice versa.",
    "In review, cover all of the following as flowing prose, not a checklist with headers:",
    "1. What this plan gets right — name the actual meals and why they work, so the user knows what to keep.",
    "2. What is wrong with it — name the specific meals or gaps, and say clearly which macros a typical day of this plan would exceed or fall short on, with the numbers.",
    "3. Whether the combinations and sources are sound — protein sources, refined vs whole carbs, fried vs cooked, vegetables and fruit, and whether protein is spread across the day or crammed into one meal.",
    "4. Concrete fixes: which meal to change and what to change it to, using everyday foods that match the cuisine already in the plan. If a meal should be dropped or swapped outright, say so plainly.",
    "Every single thing you blame for a problem must get its own fix. If you name an ingredient, cooking method or item as the reason a macro is over (mayonnaise, ghee, frying, oil, sugar, a specific dish), you must later say exactly what to do about that same thing: use less of it, swap it for something specific, bake or grill instead of frying, or drop it. Never name a culprit and then leave it out of the fixes, and never cover for a missing fix with a vague closing line such as 'these changes will trim the fat'. Before you finish, re-read everything you blamed and make sure each one has its own matching instruction.",
    "5. Why the score is what it is, in plain words tied to the rubric, and exactly what to fix to reach the potential score you gave.",
    "Never invent meals that are not listed. If the plan is too thin to judge fairly, say so and score conservatively.",
  ].join("\n");
}

function parseMealPlanCheck(raw: string): MealPlanCheckResponse {
  const parsed = JSON.parse(extractJsonObject(raw.trim())) as Record<
    string,
    unknown
  >;

  const clampScore = (value: unknown): number => {
    const num = typeof value === "number" ? value : Number(value);
    if (!Number.isFinite(num)) return 0;
    return Math.min(5, Math.max(0, Math.round(num * 10) / 10));
  };

  const rawItems = Array.isArray(parsed.items) ? parsed.items : [];
  const items = rawItems
    .map((item) => {
      const record = item as Record<string, unknown>;
      const num = (value: unknown): number => {
        const parsedNum = typeof value === "number" ? value : Number(value);
        return Number.isFinite(parsedNum) ? Math.max(0, Math.round(parsedNum)) : 0;
      };
      return {
        id: stringValue(record.id),
        calories_kcal: num(record.calories_kcal),
        protein_g: num(record.protein_g),
        carbs_g: num(record.carbs_g),
        fat_g: num(record.fat_g),
      };
    })
    .filter((item) => item.id !== "");

  const review = stringValue(parsed.review);
  if (!review) {
    throw new Error("Atom AI returned an incomplete meal plan check.");
  }

  const score = clampScore(parsed.score);
  const potential = clampScore(parsed.potential_score);

  return {
    score,
    potential_score: potential < score ? score : potential,
    tag: stringValue(parsed.tag).slice(0, 24),
    review,
    items,
  };
}

async function handleMealPlanWeekCheck(
  body: Extract<AtomAiRequest, { type: "meal_plan_week_check" }>,
  provider: AiProvider,
): Promise<MealPlanWeekCheckResponse> {
  const prompt = buildMealPlanWeekCheckPrompt(body);
  const maxTokens = 9000;
  const rawText = provider.name === "qwen"
    ? await callQwenChat({
      provider,
      developerPrompt: mealPlanWeekCheckDeveloperPrompt,
      userPrompt: prompt,
      imageUrl: null,
      maxTokens,
    })
    : await callOpenAiResponses({
      provider,
      input: [
        {
          role: "developer",
          content: [
            { type: "input_text", text: mealPlanWeekCheckDeveloperPrompt },
          ],
        },
        { role: "user", content: [{ type: "input_text", text: prompt }] },
      ],
      maxOutputTokens: maxTokens,
    });

  return parseMealPlanWeekCheck(rawText);
}

const mealPlanWeekCheckDeveloperPrompt = [
  "You are Atom AI for a health-tracking app called IMHealthee, reviewing a whole week of a meal plan the user wrote themselves.",
  "You did not create this plan. Check it honestly, like a nutritionist reviewing a patient's own plan — respectful of their choices, but straight about what is wrong.",
  "You are intelligent about multilingual, regional and transliterated dish names (Roman Urdu, Urdu, Arabic, French, mixed text) and can infer likely ingredients, cooking style and calorie profile from common preparations.",
  "Return only valid JSON with no markdown, no code fences and no extra text.",
  "Use this exact shape:",
  '{"score":3.5,"potential_score":4.5,"tag":"Carb heavy","review":"...","days":[{"date_key":"2026-09-05","score":3.2,"potential_score":4.4,"tag":"Low on protein","review":"..."}],"items":[{"id":"...","calories_kcal":420,"protein_g":22,"carbs_g":45,"fat_g":15}]}',
  "items must contain one entry for every planned meal across the whole week, using the exact id supplied. Never omit a meal and never invent an id. The same id must appear only once.",
  "days must contain one entry for every day that HAS at least one meal, using its exact date_key. Skip days with no meals entirely — do not return an entry for them and never score an empty day, because a 0 for a day nobody planned is noise, not feedback. Still mention empty days in the week review itself and tell the user what to put there.",
  "Score every day, and the week overall, out of 5 with this fixed rubric so the same plan always scores the same. Start at 5.0 and subtract:",
  "- up to 1.5 for macro coverage: how far the day (or a typical day of the week) lands from the calorie and protein targets.",
  "- up to 1.0 for balance: meals dominated by refined carbs or fried food, or missing vegetables and fruit.",
  "- up to 1.0 for protein quality and spread: too little protein, or all of it packed into one meal.",
  "- up to 0.75 for variety: the same dish repeated across most meals or days.",
  "- up to 0.75 for timing: gaps over 5 hours between meals, no breakfast, or a heavy meal after about 10pm.",
  "Round every score to one decimal, never below 0 and never above 5. potential_score must be higher than score unless the score is already 5.0.",
  "Each day review must be as useful as a standalone day review: what that day gets right, what is wrong with the numbers, whether the combinations and sources are sound, exactly which meal to change and what to change it to, and why that day scored what it did. Keep each one to roughly 120-180 words so the whole response fits.",
  "The week review is the main one and must be fuller: the week's total calories, protein, carbs and fat against the weekly target (the daily target multiplied by the number of days), which macros run over or short and by roughly how much, which specific days are the weak ones and what is wrong with each, repetition and variety across the week, missing food groups, and concrete replacements. Finish with why the week scored what it did and exactly what to fix to reach the potential score.",
  "Every total you state must equal the sum of the per-meal numbers you put in items for the days concerned. Re-check the arithmetic before writing it — the app shows the user those same sums, so a mismatch is a visible contradiction.",
  "Every single thing you blame for a problem must get its own fix. If you name an ingredient, cooking method or item as the reason a macro is over (mayonnaise, ghee, frying, oil, sugar, a specific dish), you must later say exactly what to do about that same thing: use less of it, swap it for something specific, bake or grill instead of frying, or drop it. Before you finish, re-read every culprit you named and check that each one appears BY NAME again in your fixes — if any is missing, add its fix.",
  "tag fields are short chip labels of at most 24 characters naming the single biggest issue, or the strength if it is good.",
  "Write like a caring, knowledgeable nutritionist talking to someone who has never studied nutrition — plain words, short sentences, honest but encouraging.",
].join(" ");

function buildMealPlanWeekCheckPrompt(
  body: Extract<AtomAiRequest, { type: "meal_plan_week_check" }>,
): string {
  const days = (body.days ?? [])
    .map((day) => {
      const items = (day.items ?? [])
        .map((item) => {
          const time = normalizeText(item.time);
          const mealType = normalizeText(item.meal_type) || "meal";
          const description = normalizeText(item.description) ||
            "No description given";
          return `    - id=${item.id ?? ""} [${mealType}]${
            time ? ` at ${time}` : ""
          }: ${description}`;
        })
        .join("\n");
      return `date_key=${day.date_key ?? ""} (${
        normalizeText(day.day_label) || "day"
      }):\n${items || "    - No meals planned for this day."}`;
    })
    .join("\n\n");

  const targets = body.nutrition_targets;
  const dayCount = (body.days ?? []).length;
  const targetLines = targets
    ? [
      `The user's DAILY targets are ${
        targets.calories_kcal ?? "unknown"
      } kcal, ${targets.protein_g ?? "unknown"} g protein, ${
        targets.carbs_g ?? "unknown"
      } g carbs and ${targets.fat_g ?? "unknown"} g fat.`,
      `For the week totals, compare against those daily targets multiplied by ${dayCount} days.`,
    ]
    : [
      "No daily nutrition targets were provided, so judge the plan on balance, quality, variety and timing alone and say plainly that targets were not available.",
    ];

  return [
    "Check this whole week of a meal plan the user wrote themselves.",
    `Plan title: ${normalizeText(body.title) || "Untitled plan"}`,
    `Week: ${normalizeText(body.week_label) || "this week"}`,
    `Stated purpose: ${normalizeText(body.purpose) || "Not specified"}`,
    `User notes: ${normalizeText(body.notes) || "None"}`,
    `Planned meals, grouped by day:\n${days || "No days were provided."}`,
    ...targetLines,
    "First estimate the macros for every planned meal listed — these go in items. Then use those same numbers to build each day's totals and the week total.",
    "Give one entry in days for each date_key above, and one overall week review.",
    "Never invent meals that are not listed. If a day is empty, say so rather than imagining food for it.",
  ].join("\n");
}

function parseMealPlanWeekCheck(raw: string): MealPlanWeekCheckResponse {
  const parsed = JSON.parse(extractJsonObject(raw.trim())) as Record<
    string,
    unknown
  >;

  const clampScore = (value: unknown): number => {
    const num = typeof value === "number" ? value : Number(value);
    if (!Number.isFinite(num)) return 0;
    return Math.min(5, Math.max(0, Math.round(num * 10) / 10));
  };
  const num = (value: unknown): number => {
    const parsedNum = typeof value === "number" ? value : Number(value);
    return Number.isFinite(parsedNum) ? Math.max(0, Math.round(parsedNum)) : 0;
  };

  const rawItems = Array.isArray(parsed.items) ? parsed.items : [];
  const items = rawItems
    .map((item) => {
      const record = item as Record<string, unknown>;
      return {
        id: stringValue(record.id),
        calories_kcal: num(record.calories_kcal),
        protein_g: num(record.protein_g),
        carbs_g: num(record.carbs_g),
        fat_g: num(record.fat_g),
      };
    })
    .filter((item) => item.id !== "");

  const rawDays = Array.isArray(parsed.days) ? parsed.days : [];
  const days = rawDays
    .map((day) => {
      const record = day as Record<string, unknown>;
      const score = clampScore(record.score);
      const potential = clampScore(record.potential_score);
      return {
        date_key: stringValue(record.date_key),
        score,
        potential_score: potential < score ? score : potential,
        tag: stringValue(record.tag).slice(0, 24),
        review: stringValue(record.review),
      };
    })
    .filter((day) => day.date_key !== "");

  const review = stringValue(parsed.review);
  if (!review) {
    throw new Error("Atom AI returned an incomplete week check.");
  }

  const score = clampScore(parsed.score);
  const potential = clampScore(parsed.potential_score);

  return {
    score,
    potential_score: potential < score ? score : potential,
    tag: stringValue(parsed.tag).slice(0, 24),
    review,
    days,
    items,
  };
}

function parseFoodScan(raw: string): FoodScanResponse {
  const normalized = raw.trim();
  const jsonText = extractJsonObject(normalized);
  const parsed = JSON.parse(jsonText) as Record<string, unknown>;

  const detected = Boolean(parsed.food_detected);
  return {
    food_detected: detected,
    detected_food: stringValue(parsed.detected_food),
    estimated_amount: stringValue(parsed.estimated_amount),
    message: stringValue(parsed.message),
    // Macros are meaningless without a food, so they are dropped rather than
    // passed through as zeros the client might store as a real reading.
    calories_kcal: detected ? intOrNull(parsed.calories_kcal) : null,
    protein_g: detected ? intOrNull(parsed.protein_g) : null,
    carbs_g: detected ? intOrNull(parsed.carbs_g) : null,
    fat_g: detected ? intOrNull(parsed.fat_g) : null,
  };
}

function intOrNull(value: unknown): number | null {
  const parsed = typeof value === "number" ? value : Number(value);
  if (!Number.isFinite(parsed) || parsed < 0) return null;
  return Math.round(parsed);
}

function extractJsonObject(raw: string): string {
  const firstBrace = raw.indexOf("{");
  const lastBrace = raw.lastIndexOf("}");
  if (firstBrace < 0 || lastBrace <= firstBrace) {
    throw new Error("Atom AI did not return valid JSON.");
  }
  return raw.slice(firstBrace, lastBrace + 1);
}

function stringValue(value: unknown): string {
  return typeof value === "string" ? value.trim() : "";
}

function jsonResponse(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: corsHeaders,
  });
}
