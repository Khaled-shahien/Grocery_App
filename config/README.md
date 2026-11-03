# Build configuration

One JSON file per flavor, passed with `--dart-define-from-file`:

```bash
flutter run --flavor dev --dart-define-from-file=config/dev.json
flutter build appbundle --flavor prod --dart-define-from-file=config/prod.json \
  --obfuscate --split-debug-info=build/symbols
```

| Key | Meaning |
|---|---|
| `FLAVOR` | `dev`, `staging` or `prod`. It must match `--flavor`. It selects the Firebase project and App Check providers. |
| `PRODUCTS_API_BASE_URL` | Base URL of the catalog API (HTTPS, trailing slash). |
| `HOME_API_BASE_URL` | Base URL of the home (recommended / trending) API. |
| `PRIVACY_POLICY_URL` | Public privacy-policy page. If empty, the app shows its built-in policy text. |
| `SUPPORT_EMAIL` | Contact address shown on the About screen. Optional. |

Values in these files are **not secret**: they are compiled into the app.
Never put API secrets here. Use `config/*.local.json` (gitignored) for
personal overrides.

> Every flavor currently points at the demo mockapi.io backend, because
> it's the only backend that exists. Replace the staging/prod URLs once
> a real backend is available (see `docs/DECISIONS.md` D-20).
