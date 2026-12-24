# BricksMela public app and website

Flutter workspace for the BricksMela public app (SRS v1.0.0) and the public
website. Two deliverables:

| Deliverable | Path | Who uses it |
| --- | --- | --- |
| Public app (Play Store) | `apps/bricksmela` | Tenants, owners, brokers |
| Public website | `website` | Legal pages, account deletion, listing share pages (Cloudflare Pages) |

The Super Admin app is a separate project in `../admin`, with its own copies
of the packages it uses and its own lock file. Nothing here refers to it, and
the public app contains no admin code. A fix in `bm_design`, `bm_api` or
`bm_core` that both apps need is made in both projects.

## Layout

```
packages/
  bm_design    design system: tokens, theme, motion, components (SRS Part E)
  bm_api       models, business rules, API contracts, HTTP client (/v1)
  bm_core      localisation, formatting, routes, session, settings, services
  bm_auth      welcome, role choice, sign-in, email and WhatsApp codes
  bm_listing   listing cards, details, favourites, compare, Tag, reviews
  bm_search    tenant home, smart search, results, filters, sorts
  bm_plans     plans, checkout, subscription, invoices
  bm_post      14-section listing form, photos, declaration, signature
  bm_leads     owner / broker dashboard, analytics, reviews, leads
  bm_account   account, settings, help, legal, privacy
apps/          the public application (routing, start-up wiring, native hosts)
website/       static pages + the share-page function
tool/          maintenance scripts
```

Screens depend only on the contracts in `bm_api/lib/src/contracts/apis.dart`.
The HTTP implementations in `bm_api/lib/src/http` follow the endpoints of SRS
section 25.2; the JSON shapes are defined in `codec.dart`.

## Build configuration

Nothing is hard-coded. Addresses and identifiers are passed at build time,
normally from the app's `env/production.json` with
`--dart-define-from-file=env/production.json`. A single value can still be
overridden with `--dart-define=NAME=value`. These values are public
identifiers, never secrets:

| Define | App | Meaning |
| --- | --- | --- |
| `BM_API_BASE_URL` | public | API base, e.g. `https://api.bricksmela.com/v1` (HTTPS only) |
| `BM_GOOGLE_SERVER_CLIENT_ID` | public | OAuth web client ID; Google sign-in is hidden without it |

A build without its API address shows an "App not configured" screen instead
of calling the wrong server.

The public app also needs its Firebase project (App Check and push
notifications): download `google-services.json` for the Android app
`com.bricksmela.app` from the Firebase console (Project settings, General,
Your apps) into `apps/bricksmela/android/app/`. It is never committed. A
build without it shows the same "App not configured" screen. A release build
proves itself to the server with Play Integrity, so its signing certificate
(SHA-256) must be registered for the app in the Firebase console, App Check.
A debug build prints an App Check debug token on first start; register it
under App Check, Manage debug tokens, to call the live server from it.

## Commands

Run from this folder unless noted.

```bash
flutter pub get
```

```bash
flutter analyze
```

Tests cover business rules with randomised and boundary input, the HTTP
client (token refresh, saved reads, malformed server answers), route guards,
permissions, every screen at five window sizes (down to a 320 dp phone) with
200% text, dark mode and extreme data, idle screens drawing no frames,
photo decode sizes, and the main user flows. The API double under
`apps/bricksmela/test/support/` is test-only and is never compiled into the
app:

```bash
cd packages/bm_api && flutter test
```

```bash
cd packages/bm_core && flutter test
```

```bash
cd apps/bricksmela && flutter test
```

Release builds must be signed: put a `key.properties` (store and key
passwords, alias, path to the `.jks`) in the app's `android/` folder. It is
never committed; without it the release is left unsigned and will not install.

Public app, release bundle for Google Play:

```bash
cd apps/bricksmela && flutter build appbundle --release --obfuscate --split-debug-info=build/symbols --dart-define-from-file=env/production.json
```

Public app, APKs to share directly (send `app-arm64-v8a-release.apk`):

```bash
cd apps/bricksmela && flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols --dart-define-from-file=env/production.json
```

After adding or changing any text in an `.arb` file:

```bash
python tool/arb_placeholders.py
```

then run `flutter gen-l10n` in that package. The script records placeholder
order so generated parameters match the order they appear in the sentence.

## Release signing

Release builds are signed from `android/key.properties` (never committed):

```
storeFile=/absolute/path/to/upload-keystore.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

Without that file a release build is left unsigned; it is never signed with
debug keys.

### Shared links open the app (Android App Links)

The manifest asks Android to verify `https://bricksmela.com/l/…` links. The
website answers `/.well-known/assetlinks.json` from the Cloudflare Pages
setting `ANDROID_CERT_SHA256`. Set it to the SHA-256 fingerprint of the Play
App Signing key, from Play Console > Setup > App signing. To add the upload
key as well, separate the two with a comma. Until the setting is there, the
file answers 404 and shared links open the website's share page instead of
the app.

## Text and languages

All user-facing text lives in ARB files (`lib/l10n/*_en.arb` in each
package), so another language can be added without code changes.
