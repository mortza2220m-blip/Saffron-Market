# Saffron Market

Flutter Android starter for the Persian saffron marketplace.

## Build
GitHub Actions workflow: Actions → Build Android APK → Run workflow.

Add repository Actions secrets when ready:
- `SUPABASE_URL`
- `SUPABASE_PUBLISHABLE_KEY`

The publishable key is intended for client-side use with Row Level Security enabled. Never put a Supabase secret/service-role key in the app.
