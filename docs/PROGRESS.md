# Progress

**On resume, read this file first, then `docs/DECISIONS.md` and `docs/HUMAN_ACTIONS.md`.**

Branch: `production-readiness`

| Phase | Status |
|---|---|
| 1. Discovery & audit | ✅ done (`docs/AUDIT.md`) |
| 2. Critical fixes & security | ⏳ in progress |
| 3. Architecture (combined with 5, see D-02) | ⬜ |
| 4. Performance | ⬜ |
| 5. UI/UX | ⬜ |
| 6. Testing & CI | ⬜ |
| 7. Production readiness | ⬜ |

## Current task
Phase 2, step 1: repository cleanup and dependency refresh.

## Remaining (ordered)
- [ ] P2: cleanup, deps, env/flavors, core infra (Result/Failure, Dio, DI), rules + emulator tests, App Check, release hardening
- [ ] P3/5: auth+session+router → catalog → home → cart → favorites → profile → onboarding/shell; theme, l10n, a11y
- [ ] P4: baseline + after metrics
- [ ] P6: unit/widget/golden/integration tests, CI workflow
- [ ] P7: Crashlytics/Analytics + consent, Remote Config, icons/splash, privacy manifest, store docs, backend gap, README, checklist
- [ ] Self-review, FINAL_REPORT
