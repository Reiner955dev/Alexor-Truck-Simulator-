# Social Arcade Creator Studio

Social Arcade will ship two Android applications from one repository:

- Social Arcade (com.socialarcade.app): viewer, community, profile and publishing experience.
- Social Arcade Studio (com.socialarcade.studio): creator workspace for content management, analytics, moderation and live-stream preparation.

Both clients are designed to use the same Social Arcade backend and Google identity provider. Neither APK may contain service-role keys or privileged credentials. Studio uses the signed-in user's access token; creator and moderator operations must be authorized server-side.

The Studio dashboard currently contains presentation scaffolding only. Authentication, API calls, analytics, uploads, moderation actions and live streaming remain pending until the dedicated Social Arcade backend exists and is configured.

## Backend requirements

- Dedicated Social Arcade Supabase project (not LinErse and not the legacy truck-simulator project).
- Google OAuth configured for both Android application IDs and redirect URIs.
- Stable identity strategy. If one shared Supabase user ID across apps is required, use one central Auth project and separate application data schemas/services. Signing into two independent Supabase projects with the same Google account creates different project-local user IDs.
- Short-lived user sessions and refresh-token handling.
- RLS on all user data; creator and moderator privileges checked server-side.
- Private media buckets, signed upload/download URLs, moderation status and abuse reporting.
- Separate live-stream provider/ingest service; Supabase Realtime alone is not a video broadcast server.

## Build

Run gradle :app:assembleDebug :creator-studio:assembleDebug.
