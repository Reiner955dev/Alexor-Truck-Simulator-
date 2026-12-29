# Social Arcade — Arcade Studio and Game Overlay Roadmap

## Product direction
Build an original Social Arcade experience inspired by the broad feature category of community gaming and live-streaming apps. Do not copy another app's source code, protected assets, branding, or exact screen layouts. Social Arcade owns its visual system, interaction design, and implementation.

## Product pillars
1. Live discovery: Popular, For You, New Streamers, language/category filters, live cards, preview, creator identity, game/category label, viewer count, and clear Join/Watch actions.
2. Creator studio: camera/game capture modes, title, description, game/category, thumbnail, audience/privacy, chat controls, moderator roles, stream health, and end-stream confirmation.
3. Game companion: optional floating overlay, per-game profiles, live chat events, quick controls, and opt-in game detection.
4. Community: creator profiles, follows, chat, moderation, reports, blocks, and safe invitations.
5. Account security: secure authentication, recovery, session management, and audit-friendly account actions.

## Game companion — Android constraints
- Game detection must be opt-in and transparent. Android does not provide a universal unrestricted "current game" API. A supported implementation may use Usage Access (UsageStatsManager) after the user explicitly enables it in Android Settings; it must explain what is read and why.
- A floating bubble requires the user to grant the special "display over other apps" permission. Never silently enable it or repeatedly pressure the user.
- Use a foreground service only while the user has enabled an active companion/stream session, with a persistent notification and clear stop action.
- Overlay controls must be accessible, draggable, dismissible, and respect per-game settings. Provide a non-overlay in-app control path.
- Do not capture screen/audio or start streaming without a clear user action and the required Android capture consent. Never attempt to bypass Android permission dialogs or platform restrictions.
- Game detection can be unavailable on some devices or launchers; provide manual game selection and a graceful unsupported state.
- Avoid collecting a full app-usage history. Keep detection local and process only the currently relevant package where possible.

## Overlay interaction
- Collapsed state: original Social Arcade mark, subtle live status ring, no emoji.
- Expanded panel: detected game, stream state, viewer count, chat preview, quick mute/chat/overlay settings, and a prominent Start/Join action where applicable.
- Chat events: subscribe only while the user is in a relevant live session; render incoming messages with moderation filters and rate limits; provide hide/report/block controls.
- Per-game profiles: enabled, overlay position/size, chat visibility, notification behavior, stream quality preference, and privacy defaults. Store preferences locally; sync only non-sensitive preferences if needed.

## Live and real-time architecture
- Supabase Realtime or a dedicated streaming/chat service must be evaluated before implementation. The current Android Gradle setup has Auth and Postgrest but no Realtime dependency.
- Live video transport is a separate subsystem from chat. Do not treat a database row or Realtime channel as a video-streaming backend.
- Define server-authoritative stream state, access tokens, room membership, viewer limits, moderation permissions, and reconnect behavior.
- Enforce RLS and server-side authorization for chat, invitations, follows, and stream controls. Never trust a client-supplied user ID or moderator flag.
- Add message size limits, per-user rate limits, spam controls, abuse reporting, and retention/deletion rules.

## Join-game flow
- A creator explicitly enables "Allow players to join" for a live session.
- The live card shows the game and a Join action only when the session is joinable.
- The app displays the creator's join instructions or a validated deep link where supported. It must not claim it can directly join every game; many games do not expose a public join API.
- Minecraft support must be scoped by edition/platform and tested join method. Do not assume Java, Bedrock, console, and mobile share the same flow.

## Account and recovery security
- Keep Supabase Auth as the identity provider for the shared project, while Social Arcade profile/social data remains isolated in sa_* tables.
- Do not store plaintext passwords, recovery codes, or privileged Supabase keys in the app or database.
- Prefer verified email/provider recovery and one-time, high-entropy recovery codes. Show codes once, store only secure hashes server-side, invalidate each code after use, rotate remaining codes after regeneration, and rate-limit attempts.
- A user-provided username is not a secure authentication factor. Account recovery must not rely on username alone.
- Add session listing/revocation where supported and notify users about important account-security events.
- Shared Supabase Auth settings may affect LinErse; do not change global provider or password settings without checking cross-app impact.

## Security baseline
- Keep RLS enabled and least-privilege grants for every Social Arcade table.
- Keep service_role and other privileged secrets server-side only.
- Validate authorization on the server for every privileged action.
- Add automated tests for cross-user access, private accounts, blocked users, moderator boundaries, replayed recovery codes, and rate limits.
- Run dependency, static-analysis, and release-build checks. No security design can guarantee zero attacks; use layered controls and incident response.

## Delivery phases
1. Architecture and permission UX; map current app structure and data model.
2. Game companion shell and per-game settings, with manual game selection first.
3. Opt-in game detection and overlay service, validated on real Android devices.
4. Real-time chat, moderation, and stream-state backend.
5. Creator studio, live cards, joinable sessions, and supported game integrations.
6. Account recovery and session controls.
7. End-to-end security tests, performance tests, accessibility, and debug APK verification.

## Current implementation baseline
The current Android app is a Jetpack Compose application using Supabase Auth and Postgrest. It does not yet include a game-detection service, overlay permission flow, foreground companion service, Realtime client, or video-streaming transport. Those are implementation tasks, not completed features.
