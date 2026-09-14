# Build changes — not yet released

Running list of what has changed since the last released build. Add to it as
work happens; clear it once the build has shipped and been logged to HappyApp,
so the file always describes exactly one unreleased build.

Note whether each item is an **app change** (needs a build to reach anyone) or
a **backend change** (already live via `supabase functions deploy`) — they
reach users differently.

Last released: **v1.0.3+39**, 12 September 2026 — first production build.

---

## App changes

_Nothing yet._

## Backend changes (already deployed, no build needed)

_Nothing yet._

## Migrations required before shipping

- `supabase/medicine_as_needed_logs_migration.sql`
- `supabase/health_appointment_status_migration.sql`
- `supabase/health_reminders_setup.sql`
- `supabase/ai_usage_tracking_migration.sql`

_(Still outstanding from earlier builds — they stay listed until they have
actually been run against the database. Now blocking: production users will hit
real errors without them.)_
