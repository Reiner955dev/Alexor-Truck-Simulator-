# ALEXOR TRUCK SIMULATOR — Security baseline

## Current Supabase project
- Project: `alexor-truck-simulator`
- Project ref: `ftqbpbqqqyquyufecvpu`
- Region: `us-east-1`

## Applied protections
- Row Level Security enabled on all five player tables.
- Anonymous table access revoked.
- Direct authenticated INSERT/UPDATE/DELETE privileges revoked on player tables.
- Per-user RLS policies retained; child records are additionally checked against the owner's profile.
- Foreign-key indexes added.
- Private per-user rate-limit counter with a service-role-only RPC.
- Edge Function `game-save` deployed with JWT verification enabled.
- The function verifies the user session, checks profile ownership, limits requests to 60 per user per minute, restricts save payload keys and size, and never accepts money, XP, level, fuel, inventory or purchase values as authoritative save fields.

## Edge Function contract
POST `/functions/v1/game-save` with a valid Supabase access token in `Authorization: Bearer <access_token>`.

Actions:
- `create_profile`: creates/returns a cloud profile for the authenticated user.
- `save`: saves only `truck_state`, `settings`, `route_state`, `playtime_seconds`, and `ui_preferences`.
- `load`: loads the authenticated user's save for a profile they own.

The function uses Supabase's server-side `SUPABASE_SERVICE_ROLE_KEY` only in the Edge Function environment. NEVER copy it into Godot, Android resources, GitHub, logs, screenshots, or client configuration.

## Important limitations
- The Godot client is not yet wired to Supabase Auth or this function.
- The game's current money/XP/economy logic is still client-side. Do not treat local currency, XP, delivery rewards, vehicle purchases, or company operations as cheat-proof or authoritative until moved to validated server-side transactions.
- Local files can be edited on a rooted or instrumented device. Cloud saves are not anti-cheat by themselves.
- No security control can guarantee that a database will never be breached.

## Account-owner hardening checklist
1. Enable MFA/passkeys on the Supabase owner account and GitHub account.
2. Use unique passwords and review active sessions periodically.
3. Keep GitHub repository private if source visibility is not intended; never commit secrets.
4. Review Supabase project members and remove unknown users.
5. Keep database backups enabled and periodically test restore.
6. Configure production Auth providers, email verification, and abuse protections before public launch.
7. Add monitoring/alerts for unusual Auth activity, Edge Function errors, and database usage.
8. Do not enable broad IP allowlists until the production server/network topology is known; Android players have changing IP addresses.

## Deployment and verification
The Supabase Edge Function is deployed separately. The source copy in this repository is for reproducible review and future deployments. Test with:
- no Authorization header -> 401
- invalid/expired token -> 401
- unsupported method -> 405
- save with another user's profile -> 404
- save payload containing money/XP/level -> 400
- oversized save -> 413
- excessive requests -> 429
