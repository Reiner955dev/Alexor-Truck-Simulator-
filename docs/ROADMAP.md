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
- [ ] Confirm shared Supabase Auth project and OAuth settings without editing LinErse.
- [x] Draft Social Arcade-owned core SQL schema with row-level security and moderation-safe write permissions (not yet applied).
- [ ] Implement Google sign-in and secure session handling.
- [ ] Create Social Arcade-specific profile tables and policies.
- [ ] Profile editing, avatar, bio and account settings.
- [ ] Test sign-in, sign-out, session restore and account isolation.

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
