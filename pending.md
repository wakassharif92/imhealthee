# Pending

## Supabase migrations not yet run

These SQL files exist in `supabase/` but have **not been executed** against the
database. Each one has shipped code depending on it, so the feature is broken
in the app until it runs. By convention in this project the migrations are
written here but run manually by the developer.

| File | Broken without it |
|---|---|
| `medicine_as_needed_logs_migration.sql` | "Log a dose I just took" — errors out |
| `health_appointment_status_migration.sql` | Visit Attended/Skipped status |
| `health_reminders_setup.sql` | General health reminders (operations, tests) |

The first is purely additive — no drops or alters — and also adds a missing
DELETE policy on `health_medicine_intake_logs`, without which removing a
mistakenly logged dose silently affects zero rows.

Run these before sending a build to testers, and certainly before production.

Status: written, awaiting execution.

## In-app review — needs a Play-installed build, and an App Store ID for iOS

In-app review is implemented (`lib/core/services/app_review_service.dart`) and
wired up in two places:

- **Automatic:** after a meal is saved and the sheet has closed, gated on 12+
  logged meals, 3+ days since first use, and at most one ask every 120 days.
- **Explicit:** a "Rate ImHealthee" row in Profile, which opens the Play Store
  listing rather than requesting the in-app sheet.

### Open items

1. **`_appStoreId` is empty** in `app_review_service.dart`. Android does not
   need it — Play resolves the listing from the package name — but the
   "Rate ImHealthee" row will not work on **iOS** until the app's numeric App
   Store Connect ID is filled in there.

2. **Cannot be tested from a sideloaded APK.** The in-app review sheet only
   appears when the app was installed by Play. On a Loadly build the API
   exists and silently does nothing — that is expected, not a bug. To test it,
   install from the internal testing track. Even then Play shows the sheet but
   does not submit a review, which is also expected.

### Rules that shaped the implementation — do not "improve" these

Google's policy and API behaviour make several obvious-looking changes wrong:

- **Showing the sheet is not ours to control.** `requestReview()` is a
  request; Play applies its own quota (a few times a year per user) and
  frequently shows nothing, with no callback either way. Nothing in the app
  may depend on the result.
- **Never pre-prompt.** Asking "enjoying the app?" first, asking only users
  who seem happy, or asking for 5 stars is against policy.
- **Never put `requestReview()` behind a button.** If the quota is spent the
  button does nothing and looks broken. That is why the Profile row calls
  `openStoreListing()` instead.
- The timestamp is recorded **before** the request, not after, because Play
  may show nothing — retrying on every later meal would burn the user's quota
  on repeated silent attempts.

Status: working; blocked only on the iOS App Store ID and on Play-installed
testing.

## Before the Google Ads campaign starts (~1 week out)

Analytics instrumentation is already in the code (Firebase Analytics, see
`lib/core/services/analytics_service.dart`). Ads are planned to start about a
week from 7 Sep 2026. These steps must all be done **before** the first ad
runs, or the campaign's opening week produces no usable data.

### Done

1. ~~Add `android/app/google-services.json`~~ — in place (project
   `imhealthee-4e5c9`, package `com.imhealthee.app`). Note that the Google
   Services gradle plugin fails the Android build outright if this file is
   ever removed; it does not degrade quietly.
2. ~~Verify events fire~~ — confirmed arriving in Realtime: `food_logged`,
   `paywall_viewed`, `notification_permission`, and `screen_view`, the last of
   which proves tab tracking works despite the IndexedStack.

### Must be live before ads run

2. **Get the analytics build onto the Play production track.** This is the
   one that actually ruins the campaign if missed: ad-acquired users install
   whatever is on production, so if the analytics build is still sitting in
   closed testing when ads start, they install a version with no analytics at
   all and the money buys nothing measurable. Play review plus rollout takes
   days — start this early, not on launch day.

3. **Link Firebase to Google Ads.** Without the link there is no
   campaign-level attribution in GA4, so "which campaign brought users who
   actually stayed" cannot be answered.

4. **Define conversion events (key events) in GA4 and import them into
   Google Ads.** If this is not done first, the campaign spends its first
   week optimising blind for raw installs, and that lost learning does not
   come back.
   - Optimise for `food_logged` or `profile_created` — an install that never
     logs anything is worth nothing, so raw installs is the wrong target.
   - Also mark `subscription_started` as a conversion, but do not optimise
     toward it initially; volume will be far too low for the algorithm.

5. **Verify events actually fire**, using Firebase DebugView on a real
   device. Broken instrumentation found before spending is free; found after,
   it has already cost a week of budget.

6. **Update Play's Data Safety form and the privacy policy** to declare
   analytics collection. Required, and a health app is exactly the category
   where getting this wrong causes a takedown.

### Why the week's delay is useful rather than a problem

Running analytics for a week of organic traffic first gives a **baseline**.
Without it there is nothing to compare paid users against — "paid users drop
off at 60% on day one" only means something next to the organic number. Start
analytics now, start ads after.

### Still open

- **iOS bundle ID is still `com.example.imhealthee`** (the Flutter default,
  in all three places in `ios/Runner.xcodeproj/project.pbxproj`). It must be
  changed to `com.imhealthee.app` before an iOS app can be registered in
  Firebase — and before any App Store submission. Android is unaffected.
- Nothing sent to analytics may contain health content — no food names,
  medicine names, vital values, or emotion text. Only event names and small
  enums. This rule is documented in `analytics_service.dart`; keep it when
  adding events.

Status: code done, waiting on `google-services.json` and the console work
above.

## Habits module — replaces Routine Plan (Phase 2)

Status: designed, not started. Decision taken: **Habits replaces Routine Plan**
rather than sitting alongside it. Keep the tab named **Routine** (softer than
"Habits", and users have already learned it) with habits as the model
underneath.

**Routine Plan is now hidden from the UI in two places**, both commented out
with the reason inline rather than deleted:

1. The `_MoreMenuItem` entry in `lib/modules/shell/views/app_shell_view.dart`
   — removes it from the More menu.
2. The `_RoutineStatsSection` entry in
   `lib/modules/shell/views/more_stats_sheets.dart` (~line 197) — removes the
   Routine block from More → Stats, which would otherwise report on a module
   the user can no longer open. Same pattern already used for Book Reading
   stats, directly below it.

Nothing else was touched. The module, controller, view, repository, reminders
and the `_RoutineStatsSection` widget itself all still exist and work, and
every existing plan and item log remains in the database. Un-commenting those
two blocks restores it exactly as it was.

**Decided: reminders for existing routine plans keep firing.** Reminder
scheduling is independent of the menu entry, so a user with saved plans will
still get routine notifications for a module they can no longer open. This is
intentional, not a bug — do not "fix" it by cancelling them. The reasoning is
that silently killing reminders people may still be relying on is worse than
the inconsistency, and users who don't want them can turn off "Routine
reminders" in Notification settings themselves.

Revisit when Habits ships: at that point the migration should move these
reminders onto the new habits rather than cancelling them outright.

### Why the current Routine Plan is being replaced

Three structural problems, found by reading the code — not cosmetic:

1. **The modes are decorative.** Eight modes are offered (Normal, Weekend,
   Exam, Travel, Night shift, Recovery…) but `RoutinePlanModel` has no day
   fields at all. `workingDays` / `offDays` exist only as controller draft
   state that gets flattened into a text string for the AI prompt
   (`routine_plan_controller.dart` ~line 776) and are never persisted on the
   plan. So a "Weekend routine" does nothing automatically — the user must
   switch it by hand every Saturday, which nobody will do.

2. **Every plan is created active — a real bug.** Both save paths use
   `isActive: true` (`routine_plan_controller.dart` ~lines 467 and 488), and
   reminders are scheduled for every active plan. Create a Normal routine and
   a Weekend routine and both fire — you get weekend reminders on Tuesday.

3. **It demands a full-day timetable.** Every item carries a start and end
   time (Wake up, breakfast, work, gym…). That is a lot of setup before any
   value, and a whole-day plan breaks by mid-morning in real life, after which
   the day reads as failed. Ticking ~15 items daily is not sustainable. It
   also re-asks for things the app already knows — meals live in Meal
   Plan/Food Log, medicines in Health Hub, walking in Steps — and none of them
   talk to each other.

Also worth fixing whenever this area is touched: `RoutinePlanModel` parses
`created_at`/`updated_at` without `.toLocal()` and writes them without
`.toUtc()` (`routine_plan_model.dart` ~lines 120 and 135). Same timezone bug
class that shifted appointments and food logs. Only metadata here, so it is
invisible in the UI, but it is wrong.

### What the Habits module should be

**Core object is a habit, not a scheduled day-item.** Name, plus a target:
daily, X times a week, or specific weekdays. Time and reminder optional. Three
to six habits, not fifteen — setup under a minute, value on day one.

**Days live on the habit, not on the plan.** This is what actually solves
"weekends are different": "Gym: Mon/Wed/Fri", "Late wake-up: Sat/Sun". Removes
the modes concept entirely, and with it bug 2 above.

**Three habit types** (a single check type is not enough — verified against
real examples: "read daily" works as a check, "wake up early" does not):

- **Check** — did it / didn't. Reading, gym, meditation, no phone before bed.
- **Time** — a clock time against a target. "Wake by 6:30", "sleep by 11pm",
  "last meal by 9pm". Records the actual time, so you also get a trend showing
  whether wake-up is drifting later. A plain tick throws that away and treats
  6:05 and 9:30 as the same.
- **Counter** — a number toward a target. "8 glasses of water", "8,000 steps",
  "20 pages". Tap + as you go.

**Polarity: build or quit.** Same model, one flag — but the presentation must
differ (see the bad-habits section below).

**Weekly grid with streaks.** Seven columns, one row per habit, whole week
visible without scrolling. Streaks beside each habit. The per-item log table
already exists, so this is cheap. Replaces the current done/pending list.

**Forgiveness built in.** Show "5 of 7 this week" next to the streak, allow one
skip without breaking a streak, and never render a red failed state. The
current all-or-nothing timetable is why people abandon it by mid-morning.

**Backfill.** Let users tick yesterday — people remember at night. Without it
the data is always slightly wrong, which makes streaks meaningless.

**Timeline view, not a timeline module.** A habit with a time attached *is* a
timetable entry. Users who think in schedules get a second view over the same
habits, rendering the timed ones on a day timeline. One dataset, two
presentations — no separate model, no separate module.

**Weekly AI review**, one button, same shape as the meal plan week check that
already works well. Not a per-day AI call.

### Auto-completion — the part that makes it not a chore

Habits should tick themselves from data the app already holds. Verified what
is actually available today:

- **Steps** — available now. `HealthDataType.STEPS` is the only health type
  the app reads (confirmed by grep across `lib/`). Feeds a counter habit.
- **Medicine taken** — available from Health Hub intake logs.
- **Meal timing** — available; food logs carry timestamps, so "last meal by
  9pm" can fill itself.
- **Weight and other vitals** — available from Health Hub.
- **Wake / sleep time — NOT available.** The app does not read sleep data, and
  the design should not depend on it later either: sleep data only exists if
  the person wears a watch to bed, and most do not. Keep this manual — one tap
  on a time picker each morning is acceptable for the thing someone is
  actively trying to change.

The user should only mark manually what the app genuinely cannot see.

### Bad habits (quit habits)

Worth building, and likely the more motivating half — "11 days clean" pulls
harder than "11 days of reading". Same data model plus the polarity flag, but
three behaviours must differ or it fails:

1. **Log the slip, not the day.** Never ask "did you smoke today?" every
   evening — that is a daily reminder of failure and people stop answering
   within a week. Default is success; one button: *I slipped*. Zero taps on
   good days. Note the inversion: for good habits silence means unknown, for
   bad habits silence means fine.
2. **The streak counts backwards** — "9 days since the last time" rather than
   "9 days done". Same number, very different feeling.
3. **Support reduction, not only abstinence.** Nobody goes 20 cigarettes to
   zero; real progress is 20 → 12 → 8. Allow a count with the target as a
   *ceiling* ("under 5 a day"). Otherwise someone who cut from 15 to 4 still
   sees a failed day, which is backwards.

**Triggers are where the app actually helps.** On a slip, ask why — quick
chips (After meal, Stress, With friends, Boredom, Alone, Other) plus a free
note, exactly the pattern already built for as-needed medicine logging. The
weekly review can then say something real: *"6 of your 8 slips were within an
hour of dinner."* Add a simple "what you avoided" figure too (cigarettes not
smoked, money not spent) — cheap to compute, disproportionately motivating.

**Honest limit:** the app is a mirror, not treatment. For something like
nicotine, real cessation involves medical support. Track, reflect, show
patterns, encourage — but do not imply it replaces that, and do not let the AI
give advice that sounds clinical.

**Privacy — non-negotiable.** This is a family app with shared profiles and a
PDF export. Bad habits must be **excluded from sharing and from the PDF export
by default**, opt-in per habit. Nobody sharing a health profile with a spouse
or parent wants "smoking: 12/day" travelling with it automatically. Get this
wrong once and people stop logging honestly — and dishonest data makes the
whole feature pointless.

### Open items to settle before building

- **Migration of existing routine plans.** Either convert each plan item into
  a habit, or leave old plans visible read-only and start habits fresh.
  Leaning toward converting, dropping items that have no meaningful target
  rather than migrating them as noise.
- **Overlap with the planned Book Reading module** (see `phase 2.md`), which
  already specifies a daily page target and page logging. A "Read 20 pages"
  counter habit would duplicate it. Decide which owns reading: either Book
  Reading owns it and Habits shows a read-only mirror, or the habit is a plain
  check ("read today") and page counts stay in Book Reading.
- **What gets deleted** from the current module: the eight modes, the
  full-day timetable, start/end times on every item, and the free-text context
  questionnaire (life type, job timing, working days) that exists only to feed
  an AI prompt while asking a lot before giving anything back.

Status: not started — Phase 2.

## Sign in with Apple on Android — hidden, needs Apple membership

The Apple sign-in button is currently **hidden on Android**
(`_primeSocialProviders()` in `lib/modules/auth/controllers/auth_controller.dart`
returns `false` for `Platform.isAndroid`). iOS/macOS are unaffected and still
show it.

Why it had to be hidden: Android has no native Sign in with Apple SDK, so
`signInWithApple()` falls back to `_fallbackToAppleOAuth()` — the Supabase web
OAuth flow. In that flow Supabase itself exchanges the authorization code with
Apple, and that exchange needs an Apple **client secret**. Ours is not set, so
tapping the button returned a raw `missing OAuth secret` error to the user.

The secret cannot be generated without an **active (paid) Apple Developer
Program membership**, which has lapsed. There is no code-side workaround.

To re-enable once the membership is renewed:

1. Apple Developer → **Identifiers → Services IDs** → create one (e.g.
   `com.imhealthee.app.signin` — this is separate from the bundle ID). Enable
   "Sign In with Apple" → Configure:
   - Primary App ID: `com.imhealthee.app`
   - Domains: `hozqfpuavofpprzyyigw.supabase.co`
   - Return URLs: `https://hozqfpuavofpprzyyigw.supabase.co/auth/v1/callback`
2. Apple Developer → **Keys** → new key with "Sign in with Apple" enabled →
   Register → download the `.p8` (**downloadable only once**). Note the Key ID
   and Team ID.
3. Generate the client secret JWT from the `.p8` + Team ID + Key ID + Services
   ID.
4. Supabase → Authentication → Providers → Apple:
   - **Client IDs**: `com.imhealthee.app,com.imhealthee.app.signin` — the
     bundle ID keeps the iOS native flow working, the Services ID is what the
     Android web flow sends.
   - **Secret Key (for OAuth)**: the generated JWT.
5. Remove the `Platform.isAndroid` early return in `_primeSocialProviders()`.

**Recurring maintenance:** the Apple client secret JWT expires after at most
**6 months**. When it lapses, Android Apple sign-in breaks again with the same
error (iOS native sign-in is unaffected, since it never uses the secret). A
generator script for step 3 was offered but not yet written.

Meanwhile, users who created their account with Apple on iOS cannot sign in on
Android at all — Google sign-in only works for them if their Apple ID email
matches their Google email.

Status: blocked on Apple Developer membership renewal.

## Social connection push notifications

Right now, sending or accepting a social connection request triggers no
notification in either direction. `sendInvitation()` / `acceptInvitation()`
in `lib/data/repositories/social_repository.dart` are pure database writes
with no notification hook, and the app has no push notification
infrastructure at all (no Firebase Cloud Messaging, no APNs — confirmed via
grep, nothing exists anywhere in the app).

The existing notification system (`lib/core/services/notification_service.dart`,
`flutter_local_notifications`) is local/on-device only — it can schedule
reminders on the same device, but it cannot notify a *different* user's
device when someone else sends or accepts a connection. That requires real
push notifications.

To build this for real:
1. Firebase project (FCM) + Apple Push certificates (APNs) — external setup,
   similar to the Play Console work done for billing.
2. A `device_tokens` table in Supabase, registered per user on login.
3. A Supabase Edge Function triggered on connection sent/accepted that looks
   up the other user's token and sends the push.
4. Client-side: request notification permission, register/refresh the
   token, handle the incoming push, deep-link to the Connections screen.

Lighter alternative worth considering instead of/before full push: an
in-app notification badge/inbox (no Firebase needed, shows next time they
open the app).

Status: not started — revisit later.
