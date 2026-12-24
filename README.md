# Social Arcade

![Social Arcade brand logo](brand/social-arcade-logo.svg)

**Social Arcade** is an Android-first social gaming platform combining short-form vertical video discovery with gaming communities and live streaming.

> **Tagline:** Play. Share. Connect.

## Product vision

Social Arcade brings players and creators together in one place. Its experience is inspired by the vertical discovery flow of short-video platforms and the community, gaming and live-streaming features of gaming social networks. The product will have its own identity, interface, terminology and implementation.

## Core experience

- Full-screen vertical video feed with swipe navigation.
- Separate **For You** and **Following** feeds.
- Gaming discovery by game, topic and creator.
- Creator profiles, follows and public posts.
- Comments, replies, sharing and saves.
- **Coin** as Social Arcade's own reaction feature (not called Like or Heart).
- Gaming communities and group discussions.
- Live streaming rooms with viewer chat.
- Direct messages and notifications.
- Video and clip publishing tools.
- Google sign-in, with a shared authentication identity planned with LinErse while keeping application data separate.

## Important launch principle

The platform starts with **no seeded videos, creators, communities or fake activity**. New users will see an honest empty state until real users publish content. Recommendation feeds will use Social Arcade's own content and ranking system once content exists.

## Project separation

- This repository contains **Project 1: Social Arcade** only.
- **LinErse (Project 2) is paused and must not be modified.**
- Only the account identity/authentication layer is intended to be shared. Social Arcade keeps its own profiles, posts, videos, Coins, communities, messages, notifications, storage and application tables.

## Android implementation

The initial application foundation uses Kotlin, Jetpack Compose and Material 3. The Android launcher icon is defined as a native vector/adaptive icon so the brand mark is packaged with the app when an APK is built.

## Repository map

- `app/` — Android application.
- `docs/PRODUCT_SPEC.md` — product scope and behavior.
- `docs/BRAND_GUIDE.md` — visual identity and logo usage.
- `docs/ROADMAP.md` — implementation phases.

## Build

Open this repository in Android Studio with a compatible Android SDK and Gradle installation. The project is an initial foundation; authentication, video storage/playback, live streaming and backend services are not yet implemented.

## Current status

**Foundation started — not production-ready.** No APK has been built or published yet.