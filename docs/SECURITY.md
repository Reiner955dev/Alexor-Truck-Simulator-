# ALEXOR TRUCK SIMULATOR — Security baseline

## Supabase protections deployed
- RLS enabled on all player data tables.
- Anonymous access to player tables revoked.
- Authenticated clients have read-only table grants; client-side writes are revoked.
- Per-user request limiting uses a private table and service-role-only RPC.
- Edge Functions `game-save` and `game-economy` are deployed with JWT verification enabled.
- Service-role credentials exist only in Edge Function environment variables, never in the Android client.
- Transaction ledger uses unique request IDs and profile-scoped transaction locks to prevent duplicate spending/rewards.
- Purchases, hiring, garage acquisition, refueling and delivery rewards are processed in server-side SQL transactions.
- Fuel is updated from the server transaction ledger, not accepted as a client-supplied wallet/profile value.
- Delivery contracts are created server-side; rewards and XP are calculated server-side, with a 90-second minimum duration and six-hour expiry.
- New cloud accounts are limited to three profiles; the initial cloud truck is fixed to the starter model, and saved premium truck IDs are checked against server ownership.
- Android export includes the Internet permission required for HTTPS cloud calls.
- Cloud save payloads have strict allowlists and size limits. Wallet, XP, level and purchases are excluded from client-submitted save data.

## Godot client branch
- `CloudBackend` is an autoload using only the Supabase publishable key.
- Login/signup, cloud profile creation, cloud save/load and online economy calls are wired in `security/server-save-gateway`.
- Access tokens are held in memory only; players must sign in again after restarting the app. No password or service-role key is saved.
- Cloud saves currently include truck selection, camera mode, a starter route marker and UI language; complete vehicle physics and full route progress are not yet synchronized.
- Online purchases and delivery rewards use the server. Offline mode remains local and can be modified on a modified device; offline currency must not be trusted for competitive leaderboards.

## Anti-cheat boundary
The 90-second server mission timer and idempotency checks deter trivial replay/instant reward abuse but do not prove that the physical route was driven. A modified single-player client can wait and request completion. Before public competitive leaderboards or multiplayer economy, add server-validated telemetry, replay/consistency checks, anomaly review and account enforcement. No client-only anti-cheat can guarantee prevention.

## Owner account hardening
1. Enable MFA/passkeys on Supabase and GitHub owner accounts.
2. Use unique passwords and review sessions and organization members.
3. Keep repository visibility intentional; never commit tokens, passwords, signing keys or service-role credentials.
4. Enable backups and test a restore before launch.
5. Configure email verification and abuse protection before public signup.
6. Monitor Auth, Edge Function, database and rate-limit errors.
7. Avoid IP allowlists for mobile clients; mobile IPs change frequently.

## Validation still required
- Run Godot 4.3 import/headless validation and Android export on this branch.
- Test signup/sign-in with email confirmation enabled and disabled.
- Test cross-account access, invalid JWTs, replayed request IDs, insufficient funds, duplicate purchases, mission-too-fast, expired missions and rate limits.
- Test the APK on a physical Android device, including pause/resume and network loss.
- Configure and verify Supabase backup/restore and owner MFA manually.
