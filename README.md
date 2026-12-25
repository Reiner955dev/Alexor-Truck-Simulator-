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
- Supabase schema draft: `supabase/migrations/`

## Current implementation status

The repository contains a working Android **debug build** and UI foundations. The debug APK is not a public beta or production release.

The following are still not connected to a live backend:
- Supabase Auth registration, sign-in and session restoration.
- Server-side unique username reservation and profile persistence.
- Google OAuth.
- Profile synchronization, posts and media storage.
- Real feed discovery, follows, comments and Coin persistence.
- Camera capture and video recording.
- Live video transport, real-time chat and moderation.

The SQL migration is a draft for a dedicated Social Arcade Supabase project. It has **not** been applied to a live Social Arcade backend. Do not point this app at LinErse or the old truck-simulator Supabase project.

## Build and verification

GitHub Actions runs unit tests and assembles `:app:assembleDebug` on pushes to `main`. Check the latest workflow run before treating an APK as validated.

Build locally with Android Studio and a compatible Android SDK, Java 17 and Gradle 8.9.

## Project boundaries

- This repository is for **Social Arcade**.
- LinErse remains a separate project and must not be modified.
- The old truck-simulator Supabase project must not be reused for Social Arcade.
- Keep all secrets out of the Android client; use public client configuration only and enforce access with server-side policies/RLS.
