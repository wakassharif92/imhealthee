# Pending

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
