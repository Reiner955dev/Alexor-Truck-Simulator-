# Social Arcade — Product Specification

## 1. Purpose

Social Arcade is an original social gaming network. It combines:
- Short-form vertical video discovery.
- Gaming-focused social communities.
- Live streaming and real-time viewer interaction.
- Creator profiles and publishing tools.

It is inspired by product patterns from short-video and gaming-community apps, but must not copy their branding, protected assets or exact interface.

## 2. First launch and empty-state behavior

The platform launches with its own independent content system. It must not display invented demo users, seeded videos, fake likes, fake comments or fabricated live rooms as real content.

When the content database is empty:
- The For You feed shows a designed empty state.
- Explore explains that content will appear as creators publish.
- Live shows that there are no live streams yet.
- Users can create an account and complete their profile.
- Publishing entry points explain what will become available.

When real public content exists, new users can receive recommendations without following anyone.

## 3. Main navigation

1. **Home / For You** — immersive full-screen vertical video feed, swipe up/down.
2. **Explore** — games, topics, creators, communities and trending public posts.
3. **Create** — upload a video, clip, image or text post.
4. **Live** — browse and join public live rooms; creator broadcasting is a later milestone.
5. **Profile** — avatar, display name, bio, followers, following, videos and posts.

Additional surfaces:
- Following feed.
- Comments and threaded replies.
- Direct messages.
- Notifications.
- Saved videos.
- Community pages and group discussions.
- Search.
- Settings, privacy and safety controls.

## 4. Coin interaction

The platform's primary video reaction is named **Coin**. Do not label it Heart or Like. The interaction may have a custom icon, animation and count. Coin is initially a reaction/engagement feature; it must not be represented as money, cash value or a purchase balance unless a separate compliant product decision is made.

## 5. Accounts and data boundaries

Social Arcade and LinErse share the existing Supabase Auth project so a person can use the same account in both apps. Keep each app's repositories, Android configuration, profile records, content tables, storage buckets/paths and application policies separate. Social Arcade data lives in its own `sa_*` tables; do not modify LinErse's existing `profiles` table or other LinErse data. Shared Auth identity/session is the only shared application-level account layer. Social Arcade must own separate:
- Social Arcade profile records, including an admin-controlled `is_verified` badge that users cannot self-assign.
- Videos and media metadata.
- Posts, comments and Coin reactions.
- Follow relationships.
- Communities and memberships.
- Messages and notifications.
- Live room metadata and chat.
- Storage buckets/paths and application-specific policies.

Do not copy or modify LinErse source files or overwrite its app-specific tables, storage or configuration. Configure OAuth once on the shared Supabase Auth project, then register the Social Arcade deep-link redirect separately alongside LinErse's redirect.

## 6. Initial release principles

- Android-first.
- Kotlin and Jetpack Compose.
- Dark premium gaming identity.
- Fast, accessible vertical feed.
- Honest empty states.
- No fake engagement.
- Secure media upload and playback.
- Report/block/moderation and privacy controls before public launch.
- Respect age-appropriate community safety.

## 7. Non-goals for the first foundation

The starter UI is not yet a working social network. It does not yet implement Google OAuth, backend persistence, upload, transcoding, video playback, recommendations, chat or streaming. These will be built and tested in later milestones.
