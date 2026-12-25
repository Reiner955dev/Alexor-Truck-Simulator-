# Social Arcade security baseline

This document records the security controls currently applied to Social Arcade. It is a defense-in-depth baseline, not a guarantee that the app can never be attacked.

## Android client

- Android backup is disabled.
- Cleartext HTTP traffic is disabled; the app must use TLS/HTTPS for network requests.
- Release builds enable R8 code shrinking/obfuscation and resource shrinking.
- Kotlin serialization DTOs used by the app have explicit R8 keep rules.
- The Android client contains only the Supabase publishable key. Never add a Supabase `service_role` key, database password, OAuth client secret, signing key, or other privileged secret to the APK or repository.
- OAuth uses PKCE and the `socialarcade://auth-callback` deep link. PKCE callback allowlisting and provider settings must also be correct in the Supabase dashboard.

## Supabase database

- Every Social Arcade application table uses Row Level Security.
- Anonymous users have no privileges on the `sa_*` application tables.
- Authenticated users receive column-specific grants; server-controlled fields such as `is_verified` and moderation states are not client-writable.
- Follow relationships are visible only to one of the two participants.
- Coin reactions are visible only to the reacting user or to users who can read the related post.
- Direct follows to private profiles are rejected until a proper follow-request and approval flow exists.
- The private-follow guard is a SECURITY DEFINER trigger with an empty search_path and no direct EXECUTE grants to anon/authenticated.
- The Supabase security advisor currently reports no security lints for this project.

## Continuous security checks

- GitHub Actions runs CodeQL analysis for Java/Kotlin on pushes, pull requests, and weekly.
- Pull requests run dependency review and fail on high-severity dependency findings.
- CI tests and assembles the debug APK and also assembles a minified release build to verify R8 configuration.

## Remaining release checklist

- Confirm Supabase Auth password policy, email confirmation, CAPTCHA/abuse protection, and rate limits in the dashboard.
- Enable and test MFA for privileged project administrators; use strong unique passwords and hardware-backed/passkey authentication where available.
- Confirm the Google OAuth provider configuration and exact redirect allowlist.
- Require review and passing CI/security checks before merging changes to `main`; enable repository rules/branch protection in GitHub settings.
- Review Supabase logs and security advisories regularly; rotate any credential immediately if it is ever exposed.
- Perform device-level authentication, session restoration, logout, and authorization tests before Beta.
- Add Storage buckets only with private-by-default policies, upload size/type limits, and per-user path authorization.
- Keep app-specific data in `sa_*`; do not modify LinErse tables or shared Auth configuration without an explicit migration plan.

## Reporting

Do not publish exploit details, tokens, personal data, or screenshots containing credentials in public issues. Report suspected vulnerabilities privately to the repository owner and rotate exposed credentials immediately.
