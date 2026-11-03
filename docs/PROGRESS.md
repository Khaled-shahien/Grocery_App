# Progress

**On resume, read this file first, then `docs/DECISIONS.md` and `docs/HUMAN_ACTIONS.md`.**

Branch: `production-readiness`. Temporary verification worktree: `../gw-verify` (safe to delete).

| Phase | Status |
|---|---|
| 1. Discovery & audit | ✅ done (`docs/AUDIT.md`) |
| 2. Critical fixes & security | ✅ infrastructure done. The C-02/H-01..H-06 code fixes land with the Phase 3 feature rewrites. |
| 3. Architecture (combined with 5, see D-02) | ⏳ in progress |
| 4. Performance | ⬜ |
| 5. UI/UX | ⏳ (combined with 3) |
| 6. Testing & CI | ⬜ |
| 7. Production readiness | ⬜ |

## Done in Phase 2
- Repo cleanup, dependency refresh, iOS 15 target
- Android toolchain (Gradle 9.3.1 / AGP 9.1 / Kotlin 2.4), google-services plugin removed
- INTERNET permission (C-01), backups disabled (S4)
- Firestore rules + 19 emulator tests (S1)
- Flavors + `--dart-define-from-file` config, release signing via `key.properties`, R8
- Hardened Dio (timeouts, retry, debug-only logging) (S3)
- App Check activation (S2)

## Current task
Phase 3/5: rebuild every feature on the layered template.
Already written (uncommitted at the time of writing): core error/money/theme/l10n/storage/validators;
catalog, home, auth, cart and favorites domain + data layers. Strict lint config parked at
the scratchpad path `analysis_options.strict.yaml` (restore it into the repo once the legacy code is gone).

## Remaining (ordered)
- [ ] P3/5: presentation for every feature + router + DI + bootstrap; delete legacy code; strict lints
- [ ] P4: baseline + after metrics
- [ ] P6: unit/widget/golden/integration tests, CI workflow
- [ ] P7: Crashlytics/Analytics + consent, Remote Config, icons/splash, privacy manifest, store docs, backend gap, README, checklist
- [ ] Self-review, FINAL_REPORT
