# Pending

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
