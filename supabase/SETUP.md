# ExpertPro — Supabase backend setup

This turns ExpertPro from an in-memory demo into a real product with a hosted
Postgres database, real authentication, and data that persists and syncs across
devices. Free tier throughout.

## 1. Create the project
1. Go to <https://supabase.com> and sign in (Google works).
2. **New project** → name `expertpro`, choose a nearby region, set & save a
   database password. Wait ~2 minutes for provisioning.

## 2. Create the schema
1. Sidebar → **SQL Editor** → **New query**.
2. Paste the entire contents of [`schema.sql`](schema.sql) → **Run**.
3. New query → paste [`rls.sql`](rls.sql) → **Run**.

## 3. Auth settings
- Sidebar → **Authentication** → **Sign In / Providers** (or **Settings**) →
  turn **OFF “Confirm email.”** This lets new sign-ups log in immediately.

## 4. Get your keys
**Project Settings → API.** You need:
- **Project URL** — e.g. `https://abcd.supabase.co`
- **anon public** key — safe to ship in the app (protected by RLS)
- **service_role** key — SECRET, used only by the seeder below. Never commit it
  or put it in the app.

## 5. Seed the demo data + create demo logins
From the project root:
```bash
export SUPABASE_URL="https://YOURPROJECT.supabase.co"
export SUPABASE_SERVICE_ROLE_KEY="your-service_role-key"
dart run tool/seed.dart
```
This creates a real Supabase Auth login for every seeded user and uploads all
collections. Re-running is safe (rows upsert, existing users are reused).

Demo logins (password `demo1234`): `maria@demo.com`, `carlos@demo.com`,
`info@voltedge.com`, `admin@expertpro.com`.

## 6. Run / build the app against Supabase
The credentials are injected at build time (never hard-coded):
```bash
# run locally
flutter run -d chrome \
  --dart-define=SUPABASE_URL="https://YOURPROJECT.supabase.co" \
  --dart-define=SUPABASE_ANON_KEY="your-anon-key"

# build for web deploy
flutter build web --release \
  --dart-define=SUPABASE_URL="https://YOURPROJECT.supabase.co" \
  --dart-define=SUPABASE_ANON_KEY="your-anon-key"
```
With no `--dart-define`s the app falls back to the in-memory mock backend.

## How it fits together
- `lib/core/supabase_config.dart` — reads the two dart-define values.
- `lib/data/supabase_service.dart` — loads all tables into the cache on login,
  writes every mutation back to Postgres.
- `lib/data/serialization.dart` — Dart model ⇄ Postgres row mapping.
- `lib/services/auth_service.dart` — real auth (mock fallback when unconfigured).
- The 36 UI screens were not modified; they read a synchronous cache that is now
  backed by the real database.

## Security note (post-launch hardening)
`rls.sql` currently grants any authenticated user full read/write (needed so the
app can load the marketplace into its cache). Before a real public launch,
tighten the write policies per-owner — see the TODO comment in `rls.sql`.
