# Social Arcade — Implementation Roadmap

## Phase 0 — Foundation
- [x] Confirm product name: Social Arcade.
- [x] Define product concept and feature boundaries.
- [x] Establish brand palette and logo direction.
- [x] Create Android project skeleton with Kotlin and Compose.
- [x] Add native adaptive launcher icon vector.
- [x] Add honest empty-state starter screens.
- [x] Build and validate a debug APK in GitHub Actions (debug artifact generated).
- [ ] Add final raster logo exports and splash artwork.
- [x] Implement interactive bottom navigation and first-pass Home, Explore, Create, Live and Profile screens.
- [ ] Verify the latest UI commit with a fresh CI build.

## Phase 1 — Accounts and profiles
- [x] Confirm shared Supabase Auth project without editing LinErse app files.
- [x] Apply Social Arcade-owned core SQL schema with RLS and moderation-safe write permissions to the shared project.
- [x] Create Social Arcade-specific profile, post, follow, Coin, comment, block and report tables.
- [x] Wire email/password and Google OAuth launch with PKCE deep-link handling in Android source.
- [ ] Verify OAuth redirect allowlist and run end-to-end Android account tests.
- [x] Persist initial Social Arcade profile, unique @handle, display name and bio.
- [x] Add profile name, @handle and bio editing plus sign-out in the Android UI.
- [x] Add admin-controlled blue verification badge field and protect it from client writes.
- [ ] Persist avatar/cover images through a dedicated Social Arcade Storage bucket.
- [ ] Test sign-in, sign-out, session restore and account isolation on Android.

## Phase 2 — Social content
- [ ] Social Arcade storage bucket and secure upload policies.
- [ ] Video/image publishing and metadata.
- [ ] Vertical playback feed and Following feed.
- [ ] Coin reactions, comments, replies, saves and shares.
- [ ] Creator profiles and follow graph.

## Phase 3 — Discovery and communities
- [ ] Search and Explore.
- [ ] Game/topic categories.
- [ ] Communities, memberships and posts.
- [ ] Initial recommendation ranking based only on real public content.

## Phase 4 — Communication and live
- [ ] Notifications.
- [ ] Direct messages and moderation controls.
- [ ] Live room discovery and viewer chat.
- [ ] Creator broadcasting after infrastructure and safety review.

## Phase 5 — Release readiness
- [ ] Reporting, blocking and moderation workflows.
- [ ] Privacy, retention and account deletion.
- [ ] Performance, accessibility and security testing.
- [ ] Signed release APK/AAB and store listing assets.

## Project boundary
LinErse (Project 2) remains paused. Do not edit its files or migrate its data as part of Social Arcade.
