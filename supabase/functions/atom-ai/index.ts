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

type FoodScanResponse = {
  food_detected: boolean;
  detected_food: string;
  estimated_amount: string;
  message: string;
};

type AiProvider = {
  name: "qwen" | "openai";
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
  "When target and actual nutrition numbers are both provided, health_label must reflect how far actual is from target, not just the food choices in isolation. If any of calories, carbs, or fat is roughly 20% or more above target, do not use Looks healthy or Balanced — use Heavier meal or Unhealthy instead, and say which macro is over. Only use Looks healthy or Balanced when calories, carbs, and fat are all reasonably close to target (within about 20%, above or below).",
  "healthy_or_not_reason should be a concise explanation that justifies the exact health_label chosen — if the label is Heavier or Unhealthy, name the specific macro(s) that are over target and by roughly how much; if it is Looks healthy or Balanced, briefly say why (e.g. which macros were close to target, or which food choices were genuinely good).",
  "suggestion should be specific and easy to act on. For daily reviews, write 2-4 short action points. Every macro that is significantly over target (roughly 20%+) must get its own point explaining what to moderate or swap next time — do not only list what to add for macros that are under target. If everything is within a reasonable range, say that plainly instead of inventing advice.",
  "estimated_calories must be an estimated calorie string like 450-600 kcal, 900-1200 kcal, or 0-20 kcal for low-calorie drinks.",
  "estimated_protein, estimated_carbs, and estimated_fat must be short estimated macro strings like 25-35 g, 60-80 g, or 0-2 g.",
  "atom_ai_says should be warm and clear, and must actually judge the food, not just restate it. For a single entry, use 2-4 concise sentences. For daily reviews, include headings Food review and Drinks review; for each distinct food or drink, briefly say whether it's a good, moderate, or less ideal choice for the day and why (e.g. a fried, rice-heavy, or sugary item vs. a fiber- or protein-rich one) rather than only listing the name and amount, then mention every provided log at least once and include full required-vs-actual detail.",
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
  'Use this exact shape: {"food_detected":true,"detected_food":"Chicken biryani","estimated_amount":"about 250 g","message":"Short helpful sentence."}',
  "food_detected must be true only if actual food is visible.",
  "detected_food must be a short editable food description, like 'Chicken biryani with raita' or 'Fruit chaat'.",
  "estimated_amount must be a short editable amount string, like 'about 250 g', '2 slices', '1 bowl', or '1 small packet (about 45 g)'.",
  "If no food is clearly visible, set food_detected to false and leave detected_food empty.",
  "If no food is clearly visible, leave estimated_amount empty too.",
  "message should be one short sentence. If no food is detected, clearly say that no food was detected in the image.",
].join(" ");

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
        apiKey,
        model: Deno.env.get("QWEN_MODEL") ?? "qwen3.7-flash",
        baseUrl: normalizeBaseUrl(
          Deno.env.get("QWEN_BASE_URL") ??
            "https://dashscope-intl.aliyuncs.com/compatible-mode/v1",
        ),
      });
    }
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
  const developerText =
    "You are Atom AI for IMHealthee. Provide warm, practical emotional wellness support. You are not a therapist and must not diagnose or claim to treat mental health conditions. If the user mentions self-harm, suicide, abuse, immediate danger, or inability to stay safe, tell them to contact emergency services or a trusted person immediately and keep the response direct and supportive. For non-crisis emotions, validate gently and suggest food, hydration, sleep/routine, breathing, movement, journaling, or connection actions. Return plain text, not JSON.";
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
    return 1200;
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
      "First, compare each of calories, carbs, and fat in nutrition_actuals against nutrition_targets and work out the percent over or under target for each. Then judge the overall day as healthy, balanced, unhealthy, light, or heavier based on that — a day where calories and/or carbs are roughly 20% or more above target is Heavier or Unhealthy, not Looks healthy or Balanced, even if the individual foods sound ordinary. Say explicitly which macro(s) pushed the day over, with the actual vs target numbers.",
      "Give a full required vs actual breakdown for calories, protein, carbs, fat, and water.",
      "Count meals separately from drinks. If fewer than 3 meals are logged, say that at least 3 meals should be logged for a complete day review.",
      "Use separate Food and Drinks sections in atom_ai_says.",
      "In Food review, don't just list what was eaten — for each distinct food, say plainly whether it was a good choice, an okay choice, or a less ideal choice for today, and the simple everyday reason why (e.g. 'the fries and white rice are a lot of refined carbs and fried fat for one day' or 'the dal is a good source of plant protein and fiber'). If the same food repeats, say so once and note the repetition adds up.",
      "In Drinks review, mention every drink log by name and amount, then judge hydration quality, caffeine, sugar, dairy, alcohol, and water intake. If an energy drink, soda, or sugary drink was logged late at night, call that out specifically — caffeine or sugar late at night can disrupt sleep on top of the calories.",
      "Each entry above includes its logged time. Pay attention to meal timing: flag a meal logged late at night (roughly 11pm-5am) as close to typical sleep hours and explain why eating that late can affect digestion and sleep quality; flag a first meal of the day logged after about 11am as a late start that can leave someone low on energy; flag any gap of 5+ hours between two meals as long enough to risk a blood sugar dip and overeating at the next meal. Only mention timing issues that actually appear in the logged times — do not invent one if the timing looks normal, and say so briefly instead.",
      "healthy_or_not_reason must summarize the whole day, not just one meal. It must mention meal count, drink count, exactly which macros are over or under target and by roughly how much, water/hydration status, and any meal-timing pattern worth noting. If everything looked genuinely good, say clearly what was done right (e.g. balanced macros, good protein sources, well-spaced meals) so the user knows what to repeat.",
      "suggestion must be clearer than a single sentence. Include concrete next steps: for every macro significantly over target, name it and suggest a specific swap or portion change (not just praise); for anything under target, say what to add; mention how much water remains if relevant; and if a timing issue was flagged, give a specific timing adjustment (e.g. 'try to have dinner by 9pm instead of midnight').",
      "Write like a caring, knowledgeable nutritionist explaining things simply to a patient who has never studied nutrition — plain words, short sentences, practical and specific, encouraging rather than judgmental, but still honest about what needs to change. Keep it clear that everything is estimated.",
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
    "Include short sections: I hear you, Food and hydration, Routine reset, One thing to do now, A line to hold onto.",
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

  const rawText = provider.name === "qwen"
    ? await callQwenChat({
        provider,
        developerPrompt: foodScanDeveloperPrompt,
        userPrompt:
          "Identify the food in this image. If there is no visible food, say so in the JSON.",
        imageUrl,
        maxTokens: 180,
      })
    : await callOpenAiFoodScan(provider, imageUrl);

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
): Promise<string> {
  return callOpenAiResponses({
    provider,
    maxOutputTokens: 180,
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
            text:
              "Identify the food in this image. If there is no visible food, say so in the JSON.",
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
}: {
  provider: AiProvider;
  developerPrompt: string;
  userPrompt: string;
  imageUrl?: string | null;
  maxTokens: number;
  responseFormatJson?: boolean;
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
      ...(responseFormatJson
        ? { response_format: { type: "json_object" } }
        : {}),
    }),
  });

  const data = await aiResponse.json();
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

function parseFoodScan(raw: string): FoodScanResponse {
  const normalized = raw.trim();
  const jsonText = extractJsonObject(normalized);
  const parsed = JSON.parse(jsonText) as Record<string, unknown>;

  return {
    food_detected: Boolean(parsed.food_detected),
    detected_food: stringValue(parsed.detected_food),
    estimated_amount: stringValue(parsed.estimated_amount),
    message: stringValue(parsed.message),
  };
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
