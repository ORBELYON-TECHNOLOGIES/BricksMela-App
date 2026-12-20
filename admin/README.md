# BricksMela Super Admin app

Flutter workspace for the BricksMela Super Admin app and web panel
(admin.bricksmela.com), SRS v1.0.0. It is an independent project: it has its
own copies of the three packages it uses and its own lock file, and nothing
here refers to the public app in `../app`. A fix in `bm_design`, `bm_api` or
`bm_core` that both apps need is made in both projects.

## Layout

```
packages/
  bm_design    design system: tokens, theme, motion, components (SRS Part E)
  bm_api       models, business rules, API contracts, HTTP client
  bm_core      localisation, formatting, routes, session, settings, services
apps/
  bricksmela_admin   the Super Admin application (Android and web)
tool/          maintenance scripts
```

## Build configuration

Nothing is hard-coded. The API address is passed at build time, normally from
`apps/bricksmela_admin/env/production.json` with
`--dart-define-from-file=env/production.json`. It is a public identifier, not
a secret:

| Define | Meaning |
| --- | --- |
| `BM_ADMIN_API_BASE_URL` | Staff API base, e.g. `https://api.bricksmela.com/admin/v1` |

A build without its API address shows an "App not configured" screen instead
of calling the wrong server.

## Commands

Run from this folder unless noted.

```bash
flutter pub get
```

```bash
flutter analyze
```

```bash
cd apps/bricksmela_admin && flutter test
```

```bash
cd packages/bm_api && flutter test
```

The admin app's `api_contract_test.dart` parses
`apps/bricksmela_admin/test/fixtures/admin_api.json`, which the server's
`TestAdminAppFixtures` records (see the server repository's README).

Private APKs for staff phones:

```bash
cd apps/bricksmela_admin && flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols --dart-define-from-file=env/production.json
```

Web panel (served behind Cloudflare Access):

```bash
cd apps/bricksmela_admin && flutter build web --release --dart-define-from-file=env/production.json
```

After adding or changing any text in an `.arb` file:

```bash
python tool/arb_placeholders.py
```

then run `flutter gen-l10n` in that package.

## Release signing

Release builds are signed from `apps/bricksmela_admin/android/key.properties`
(never committed):

```
storeFile=/absolute/path/to/upload-keystore.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

Without that file a release build is left unsigned; it is never signed with
debug keys.
