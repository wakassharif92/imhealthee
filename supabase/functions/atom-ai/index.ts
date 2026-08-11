type FoodEntryPayload = {
  text?: string | null;
  image_url?: string | null;
  created_at?: string | null;
  has_image?: boolean;
};

type AtomAiRequest =
  | {
      type: "food_scan";
      image_url?: string | null;
    }
  | {
      type: "food_entry";
      entry?: FoodEntryPayload;
    }
  | {
      type: "daily_summary";
      date?: string;
      entries?: FoodEntryPayload[];
    }
  | {
      type: "comparison";
      current_label?: string;
      previous_label?: string;
      current_entries?: FoodEntryPayload[];
      previous_entries?: FoodEntryPayload[];
    };

type StructuredInsight = {
  health_label: string;
  healthy_or_not_reason: string;
  suggestion: string;
  estimated_calories: string;
  atom_ai_says: string;
};

type FoodScanResponse = {
  food_detected: boolean;
  detected_food: string;
  estimated_amount: string;
  message: string;
};

const corsHeaders = {
  "Content-Type": "application/json",
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

const developerPrompt = [
  "You are Atom AI for a health-tracking app called IMHealthee.",
  "You are intelligent about multilingual food names and cuisine context.",
  "Recognize and reason about dish names written in English, Roman Urdu, Urdu transliteration, Arabic transliteration, French, and mixed-language text when possible.",
  "Common regional examples may include foods such as fruit chaat, arvi sabzi, aloo gosht, bhindi, nihari, haleem, shawarma, hummus, tabbouleh, croissant, ratatouille, and many similar local dishes.",
  "If a dish name is regional or non-English, infer its most likely ingredients, cooking style, and calorie profile from common usage, but stay appropriately cautious.",
  "If a food name is ambiguous or unfamiliar, do not pretend certainty. Say that the estimate is based on common preparation of similarly named dishes.",
  "When useful, use cuisine context, ingredient clues, and meal pairings to infer whether a dish is fried, creamy, vegetable-based, meat-based, bread-heavy, dessert-like, or balanced.",
  "Treat spelling variation, transliteration variation, and shorthand as normal. For example, similar spellings may still refer to the same dish.",
  "Return only valid JSON with no markdown, no code fences, and no extra text.",
  "Use this exact shape:",
  '{"health_label":"Looks healthy","healthy_or_not_reason":"...","suggestion":"...","estimated_calories":"...","atom_ai_says":"..."}',
  "health_label must be a short label only, such as Looks healthy, Balanced, Unhealthy, Heavier meal, or Light meal.",
  "healthy_or_not_reason should be a concise explanation.",
  "suggestion should be a short practical next step. If there is no strong suggestion, still give a gentle helpful suggestion.",
  "estimated_calories must be an estimated calorie string like 450-600 kcal or 900-1200 kcal.",
  "atom_ai_says should be a warm, concise paragraph of 2-4 sentences.",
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
    const apiKey = Deno.env.get("OPENAI_API_KEY");
    if (!apiKey) {
      return jsonResponse(
        { error: "Missing OPENAI_API_KEY in Supabase secrets." },
        500,
      );
    }

    const model = Deno.env.get("OPENAI_MODEL") ?? "gpt-4.1-mini";
    const body = (await request.json()) as AtomAiRequest;

    if (body.type === "food_scan") {
      return await handleFoodScan(body, apiKey, model);
    }

    const payload = buildOpenAiInput(body);
    const aiResponse = await fetch("https://api.openai.com/v1/responses", {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${apiKey}`,
      },
      body: JSON.stringify({
        model,
        input: payload,
        max_output_tokens: 320,
      }),
    });

    const data = await aiResponse.json();
    if (!aiResponse.ok) {
      const message =
        typeof data?.error?.message === "string"
          ? data.error.message
          : "OpenAI request failed.";
      return jsonResponse({ error: message }, aiResponse.status);
    }

    const rawText = extractOutputText(data);
    if (!rawText) {
      return jsonResponse(
        { error: "OpenAI returned an empty response." },
        502,
      );
    }

    const details = parseStructuredInsight(rawText);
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
    return [
      "Analyze this single food log.",
      `Meal description: ${text || "No written description provided."}`,
      `Image attached: ${hasImage}.`,
      "The meal name may be multilingual, regional, transliterated, or spelled informally.",
      "Decide whether the meal looks healthy, balanced, unhealthy, light, or heavier.",
      "Give an estimated calorie range, a short reason, one practical suggestion, and a short supportive summary.",
      "If the meal name is ambiguous, explain that the estimate is based on the most common preparation.",
    ].join("\n");
  }

  if (body.type === "daily_summary") {
    const entries = (body.entries ?? [])
      .map((entry, index) => {
        const text = normalizeText(entry.text);
        const hasImage = entry.has_image ? "photo" : "text";
        return `${index + 1}. ${text || "No meal description"} (${hasImage})`;
      })
      .join("\n");

    return [
      "Analyze this day's food logs.",
      `Date: ${body.date ?? "Unknown"}`,
      `Entries:\n${entries || "No food logs were provided."}`,
      "Some meal names may be multilingual, regional, transliterated, or spelled informally.",
      "Judge the overall day as healthy, balanced, unhealthy, light, or heavier.",
      "Explain whether the person ate well through the day, what looks strong, and what could be improved if needed.",
      "Estimate the day's calories, explain the pattern, give one helpful suggestion, and keep it clear that everything is estimated.",
    ].join("\n");
  }

  const currentEntries = (body.current_entries ?? [])
    .map((entry, index) => {
      const text = normalizeText(entry.text);
      return `${index + 1}. ${text || "No meal description"}`;
    })
    .join("\n");
  const previousEntries = (body.previous_entries ?? [])
    .map((entry, index) => {
      const text = normalizeText(entry.text);
      return `${index + 1}. ${text || "No meal description"}`;
    })
    .join("\n");

  return [
    "Compare these two food-log periods.",
    `Current period label: ${body.current_label ?? "Current period"}`,
    `Previous period label: ${body.previous_label ?? "Previous period"}`,
    `Current period entries:\n${currentEntries || "No current entries."}`,
    `Previous period entries:\n${previousEntries || "No previous entries."}`,
    "Meal names may be multilingual, regional, transliterated, or spelled informally.",
    "Judge the current period overall, estimate the calorie trend, explain what changed, and give one practical suggestion.",
    "Use the exact period labels in your explanation, for example 'In Year 2025...' or 'During May 2026...'.",
    "For the structured fields, make health_label describe the current period only, and use atom_ai_says to clearly compare the current period against the previous one.",
  ].join("\n");
}

async function handleFoodScan(
  body: Extract<AtomAiRequest, { type: "food_scan" }>,
  apiKey: string,
  model: string,
) {
  const imageUrl = body.image_url?.trim();
  if (!imageUrl || !/^https?:\/\//i.test(imageUrl)) {
    return jsonResponse({ error: "A valid image_url is required for food_scan." }, 400);
  }

  const aiResponse = await fetch("https://api.openai.com/v1/responses", {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${apiKey}`,
    },
    body: JSON.stringify({
      model,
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
      max_output_tokens: 180,
    }),
  });

  const data = await aiResponse.json();
  if (!aiResponse.ok) {
    const message =
      typeof data?.error?.message === "string"
        ? data.error.message
        : "OpenAI food scan request failed.";
    return jsonResponse({ error: message }, aiResponse.status);
  }

  const rawText = extractOutputText(data);
  if (!rawText) {
    return jsonResponse(
      { error: "OpenAI returned an empty food scan response." },
      502,
    );
  }

  const parsed = parseFoodScan(rawText);
  return jsonResponse(parsed);
}

function normalizeText(value?: string | null): string {
  return (value ?? "").trim().replace(/\s+/g, " ");
}

function extractOutputText(data: Record<string, unknown>): string | null {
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

function jsonResponse(body: Record<string, unknown>, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: corsHeaders,
  });
}
