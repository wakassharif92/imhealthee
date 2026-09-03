# IMHealthee Codex Notes

## What We Have Achieved So Far

- Built IMHealthee as a modular Flutter/GetX app with feature areas for auth, food logs, social sharing, AI insights, steps, profile, and subscriptions.
- Added the clean project structure under `lib/core`, `lib/data`, `lib/modules`, `lib/routes`, and `lib/bindings`.
- Implemented Supabase-backed user/session flows, profile selection, sub profiles, and public/private profile behavior.
- Added food logging with text, meal image upload, image scanning, timeline display, grouped day headers, and AI food insights.
- Added social screens for shared feed, connections, public profiles, search, and shared food history.
- Added AI consent handling for App Review: users are asked before personal food data is sent for AI analysis, and consent is stored locally and in Supabase.
- Added daily, weekly, monthly, and per-food AI insight flows, protected by consent and subscription usage limits.
- Added a light/dark theme, Helvetica Neue typography, page title tabs, and a glass-style bottom navigation bar.
- Updated the bottom nav to Log, Steps, Add, Social, and Profile, with AI moved to a floating action button.
- Added steps support through Apple Health and Health Connect related plugins.
- Added subscription screens, product loading, usage limits, and iOS App Store purchase syncing hooks.
- Updated the public privacy policy content on the Bits O'Clock website to mention IMHealthee AI insights and third-party AI processing.
- Migrated Android Gradle files toward the modern Flutter plugin setup and raised Android min SDK to 26 for the `health` plugin.
- Added Android OAuth callback handling for Google and Apple login through `flutter_web_auth_2`.
- Incremented the app version to `1.0.3+4` for App Store deployment.
- Added Supabase AI provider switching for Atom AI: Qwen Flash can run first, OpenAI can run as fallback, or either provider can run alone through Supabase secrets.

## Current Android Notes

- Android build configuration has been partially modernized for current Flutter stable.
- Google/Apple login on Android now needs Supabase redirect allow-list support for:

```text
imhealthee://login-callback
```

- Android subscriptions are not complete yet. The current purchase service is still App Store focused and must be expanded for Google Play Billing before Android release.

## Add Flow And Drink Logging

The Add flow now supports structured food/drink logging:

- Tapping the center plus button opens a themed bottom sheet.
- The sheet asks whether the user wants to add Food or Drink.
- Food opens the existing editable food sheet.
- Drink opens a fast drink picker with common drinks.
- The user selects one drink at a time.
- After choosing a drink, a glass appears in the center.
- A horizontal slider controls amount in ml/litre.
- As the amount increases, the glass fill/size increases visually.
- Saving a drink adds a structured `drink` row to `food_logs` with drink name, ml amount, and tags for hydration/caffeine/alcohol/sugar style analysis.
- Supabase now needs `supabase/drink_logs_migration.sql` applied to store drink structure in production.
