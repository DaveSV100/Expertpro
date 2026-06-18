# ExpertPro

A premium services marketplace built with **Flutter** for **iOS, Android and web** — connecting customers with technicians, engineers, freelancers and service companies. Think Amazon/Mercado Libre usability, adapted for services: search, compare, chat, book instantly or by quote, pay in escrow, and review.

## Run it

```bash
flutter pub get
flutter run -d chrome     # web
flutter run               # iOS simulator / Android emulator
flutter test              # test suite
```

### Demo accounts (password: `demo1234`)

| Role     | Email                 |
|----------|-----------------------|
| Customer | `maria@demo.com`      |
| Provider | `carlos@demo.com`     |
| Company  | `info@voltedge.com`   |
| Admin    | `admin@expertpro.com` |

One-tap demo chips are also on the login screen. The app ships fully seeded: 15 users, 10 categories, 20 services, 10 bookings across every status, quotes, payments, payouts, reviews (including an AI-flagged one), chats, notifications, portfolios, availability schedules and AI suggestions — so every flow is testable end to end.

## What's inside

**Customer** — marketplace home with categories/featured/AI recommendations, natural-language (semantic) search with filters and sorting, rich provider profiles (portfolio, certifications, reviews, similar pros), 4-step booking flow (instant or quote), escrow payments with promo codes, chat, favorites & saved searches, multi-dimension reviews, notifications with AI digest, support center and disputes.

**Provider / Company** — dashboard with KPIs and AI profile coach, lead inbox with AI-drafted quotes, service catalog management with AI tagging, weekly availability + blackout dates, portfolio galleries (before/after), earnings & payouts, verification requests, AI reply drafts in chat, company team card.

**Admin** — KPIs (GMV, fees, users), user suspension with AI risk scores, verification approvals, dispute resolution (refund/release), AI-flagged review moderation, catalog/featured/promo management, and a full AI transparency log.

**AI features** — semantic search, smart matching (need/budget/urgency/availability), customer assistant (problem → category + pros), provider assistant (profile score, pricing benchmarks, lead tips), request summarization, quote drafting, reply drafts, review/chat moderation, risk signals, portfolio tagging, notification digests and a support FAQ assistant.

## Architecture

```
lib/
├── main.dart              # entry point
├── core/                  # theme (design system), formatters, responsive helpers
├── models/                # all 30 collections as plain Dart models
├── data/
│   ├── mock_database.dart # in-memory backend (singleton, all collections)
│   ├── seed_data.dart     # realistic demo data
│   └── repositories.dart  # data access layer — swap for a real API here
├── services/
│   ├── auth_service.dart  # session + mock auth (swap for Firebase/your IdP)
│   └── ai_service.dart    # deterministic on-device AI engine (swap for Claude API)
├── state/app_state.dart   # app façade: repo + auth + ai + mutations (Provider)
├── router/                # go_router config + role-aware nav shell
├── widgets/               # reusable marketplace components
└── screens/               # auth, customer, provider, admin, shared
```

Design decisions:

- **Repository pattern over an in-memory store** — the UI never touches storage directly. Replacing `MockDatabase` with Firestore/Supabase/REST means re-implementing `Repositories` only.
- **`AiService` as a seam** — every AI feature is a method with plain inputs/outputs and is logged to `ai_activity_logs`. Point the methods at a hosted LLM (e.g. the Claude API) without touching any screen.
- **Role-based routing** — `go_router` redirect guards handle auth, onboarding completion and role-gated areas (`/admin`). The nav shell renders a bottom bar on mobile and a rail on web/desktop.
- **Responsive** — mobile-first; grids and max-width content adapt at 700px/1100px breakpoints.

## Production checklist (post-MVP)

- Swap mock auth for Firebase Auth / Cognito (password hashing, sessions, OAuth)
- Replace `MockDatabase` with a hosted backend + persistence
- Wire `AiService` to the Claude API for true generative matching/drafting
- Stripe Connect (or similar) for real escrow payments and payouts
- Push notifications (FCM/APNs), file/photo upload, maps for service areas
