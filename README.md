# Social Arcade

![Social Arcade brand logo](brand/social-arcade-logo.svg)

**Play. Share. Connect.**

Social Arcade is an Android-first social gaming app built with Kotlin, Jetpack Compose and Material 3. This repository is the Social Arcade application; the historical repository name `Alexor-Truck-Simulator-` is not the product name.

## Product

- Vertical gaming video discovery with For You and Following surfaces.
- Creator profiles, posts, follows and Coin reactions.
- Explore for games, creators and communities.
- Create flow for camera and gallery media.
- Live discovery and a landscape Creator Studio.
- Settings, privacy and safety surfaces.

## Android project

- Application ID: `com.socialarcade.app`
- Main app: `app/`
- Integrated Creator Studio UI: `app/src/main/java/com/socialarcade/app/MainActivity.kt`
- Brand assets: `brand/`
- Product and implementation notes: `docs/`
- Supabase migrations for the shared Auth project and Social Arcade-owned tables: `supabase/migrations/`

## Current implementation status

The repository contains a working Android **debug build** and UI foundations. The debug APK is not a public beta or production release.

### Connected foundation
- Shared Supabase Auth client points to the existing LinErse Supabase project.
- Social Arcade's own `sa_*` database tables are applied in that shared project; the existing LinErse `profiles` table is unchanged.
- RLS is enabled on all seven Social Arcade tables; Supabase security and performance checks currently report no issues.
- Email/password sign-up and sign-in, Google OAuth launch, PKCE deep-link handling, sign-out, and Social Arcade profile create/edit are implemented in the Android source. The Kotlin integration build passed; the latest callback/badge refinements are still in CI. Add `socialarcade://auth-callback` to the shared Supabase Auth Redirect URLs allowlist before device testing.

### Still pending
- End-to-end email confirmation, Google callback and session restoration tests on Android.
- Profile editing and synchronization beyond initial profile creation.
- Social Arcade media storage bucket and secure upload policies.
- Posts, video playback, feed discovery, follows, comments and Coin persistence.
- Camera capture and video recording.
- Live video transport, real-time chat and moderation.

Do not add a second Supabase project for Social Arcade. Both apps share the existing Auth identity; Social Arcade app data stays in its own `sa_*` tables. Never modify LinErse's existing tables or application files from this repository.

## Build and verification

GitHub Actions runs unit tests and assembles `:app:assembleDebug` on pushes to `main`. Check the latest workflow run before treating an APK as validated.

Build locally with Android Studio and a compatible Android SDK, Java 17 and Gradle 8.9.

## Project boundaries

- This repository is for **Social Arcade**.
- LinErse keeps its own repository and app-specific tables.
- Both apps share only the existing Supabase Auth identity/session; Social Arcade data remains in `sa_*` tables.
- Keep all secrets out of the Android client; use public client configuration only and enforce access with server-side policies/RLS.
