type HydrationWeatherRequest = {
  latitude?: number;
  longitude?: number;
};

type WeatherApiCurrentResponse = {
  location?: {
    name?: string;
    region?: string;
    country?: string;
  };
  current?: {
    temp_c?: number;
    feelslike_c?: number;
    humidity?: number;
    condition?: {
      text?: string;
    };
  };
  error?: {
    message?: string;
  };
};

const corsHeaders = {
  "Content-Type": "application/json",
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    if (req.method !== "POST") {
      return jsonResponse({ error: "POST is required." }, 405);
    }

    const apiKey = Deno.env.get("WEATHERAPI_KEY")?.trim();
    if (!apiKey) {
      return jsonResponse(
        { error: "WEATHERAPI_KEY is not configured." },
        500,
      );
    }

    const body = await req.json() as HydrationWeatherRequest;
    const latitude = Number(body.latitude);
    const longitude = Number(body.longitude);
    if (!Number.isFinite(latitude) || !Number.isFinite(longitude)) {
      return jsonResponse(
        { error: "latitude and longitude are required." },
        400,
      );
    }

    const weatherUrl = new URL("https://api.weatherapi.com/v1/current.json");
    weatherUrl.searchParams.set("key", apiKey);
    weatherUrl.searchParams.set("q", `${latitude},${longitude}`);
    weatherUrl.searchParams.set("aqi", "no");

    const weatherResponse = await fetch(weatherUrl);
    const weather = await weatherResponse.json() as WeatherApiCurrentResponse;
    if (!weatherResponse.ok) {
      return jsonResponse(
        {
          error: weather.error?.message ?? "WeatherAPI request failed.",
        },
        weatherResponse.status,
      );
    }

    const tempC = numberValue(weather.current?.temp_c);
    const feelsLikeC = numberValue(weather.current?.feelslike_c) ?? tempC;
    const humidity = numberValue(weather.current?.humidity);
    const adjustmentMlPerKg = weatherAdjustmentMlPerKg({
      tempC,
      feelsLikeC,
      humidity,
    });
    const locationName = [
      weather.location?.name,
      weather.location?.country,
    ]
      .filter((part) => typeof part === "string" && part.trim() !== "")
      .join(", ");

    return jsonResponse({
      adjustment_ml_per_kg: adjustmentMlPerKg,
      temp_c: tempC,
      feelslike_c: feelsLikeC,
      humidity,
      condition: weather.current?.condition?.text ?? null,
      location_name: locationName || null,
      provider: "WeatherAPI.com",
      source: "weatherapi_current",
      attribution: "Weather data by WeatherAPI.com",
    });
  } catch (error) {
    const message =
      error instanceof Error ? error.message : "Unexpected weather error.";
    return jsonResponse({ error: message }, 500);
  }
});

function weatherAdjustmentMlPerKg({
  tempC,
  feelsLikeC,
  humidity,
}: {
  tempC?: number;
  feelsLikeC?: number;
  humidity?: number;
}): number {
  const heat = feelsLikeC ?? tempC;
  if (heat == null) {
    return 0;
  }

  var adjustment = 0;
  if (heat >= 38) {
    adjustment += 10;
  } else if (heat >= 35) {
    adjustment += 8;
  } else if (heat >= 30) {
    adjustment += 5;
  } else if (heat >= 26) {
    adjustment += 2.5;
  }

  if ((humidity ?? 0) >= 75 && heat >= 28) {
    adjustment += 2;
  }

  return Math.min(Math.max(adjustment, 0), 12);
}

function numberValue(value: unknown): number | undefined {
  return typeof value === "number" && Number.isFinite(value)
    ? value
    : undefined;
}

function jsonResponse(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: corsHeaders,
  });
}
