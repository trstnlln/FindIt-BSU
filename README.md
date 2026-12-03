# FindIt BSU

A Flutter lost-and-found app for the Batangas State University Alangilan campus.
The refreshed design uses Spartan red and white, with a shared search-pin
logo and Android, iOS, and web icons.

## Using the app

- Explore shows open reports by default. Use the Status filter for claimed or
  returned reports. Use Category to find bags, electronics, and IDs or cards.
- Report item starts with a Lost or Found choice. **Resume draft** restores
  saved report details on the same device. Reattach photos and re-enter private
  verification details before submitting.
- Open reports show possible matches and explain which category, location, or
  title keywords matched.
- My Activity shows the next step for claims, pickup, and return confirmation.
  Returned items remain in history with their chats and recorded return dates.
- The bell opens the alerts inbox. Message alerts open the conversation and
  claim alerts open the relevant claim. Live in-app alerts work on Firebase Spark.

Open the [hosted web app](https://finditbsu.web.app/) on a phone. In Safari on
iPhone, use **Share → Add to Home Screen**. In Chrome on Android, use
**Install app** or **Add to Home screen**.

## Development

Use Flutter **3.47.9** (Dart **3.13.7**) or a compatible newer stable release.
The cloud setup installed this SDK at `/workspace/.tools/flutter`.

```sh
export PATH="/workspace/.tools/flutter/bin:$PATH"
# These writable cache paths are useful in the managed cloud environment.
export PUB_CACHE=/workspace/.cache/pub
export XDG_CONFIG_HOME=/workspace/.config
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter build web
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 8080
```

Use the existing checkout in cloud tasks; do not create a Git worktree unless
explicitly requested. Servers must be restarted in each new task.

The Firebase configuration is in `lib/firebase_options.dart`. Email/password
sign-in must be enabled for the configured project. Campus access requires a
verified `g.batstate-u.edu.ph` account or a verified staff account with Firebase
administrator approval.

Photos use the existing Cloudinary unsigned upload preset in
`lib/services/item_service.dart`. Check the Cloudinary account's preset and file
restrictions before a production release. No real accounts or uploads are created
by the automated tests.

For cloud web runs, the network policy must permit `storage.googleapis.com`,
`www.gstatic.com`, and `fonts.gstatic.com` as well as the package-manager preset.
Live authentication, database, and upload operations also need their Firebase and
Cloudinary endpoints; those operations were not verified against production.

## Firestore regression tests

Node 22+ and Java 21 are required. The suite runs against an isolated demo
Firestore emulator, never the production project.

```sh
cd tooling/firebase
npm ci
npm test
```

The tests cover atomic report/private-detail creation, answer privacy, campus
identity, scoped claim reads, ownership immutability, claimant approval denial,
closed reports, and preventing two approvals for the same item. Permission-denied
logs for negative tests are expected.

## Firebase Hosting release

From the repository root, an authorized Firebase maintainer can build and
deploy the Spark-compatible web app. Example for Windows PowerShell:

```powershell
flutter build web --release
if ($LASTEXITCODE -ne 0) { throw 'Web build failed.' }
'{"hosting":{"public":"build/web","ignore":["**/.*"],"rewrites":[{"source":"**","destination":"/index.html"}]}}' |
  Set-Content -Encoding ascii .\firebase.hosting.json
firebase deploy --only hosting --project finditbsu --config .\firebase.hosting.json
```

For a fresh project or a release with Firestore rule changes, review and test
the rules before deploying them separately:

```sh
firebase deploy --only firestore:rules --project finditbsu
```

Lock-screen push notifications need a configured sender. See
[device notification setup](docs/release-and-testing.md#4-notifications-and-crash-reporting)
for the optional Firebase Functions setup on Blaze.

## Brand assets

The logo master is `assets/branding/findit-logo.png`; `BrandLogo` renders it in the
app, and launcher sizes are included in the native projects and web manifest.
The app palette and common component styles live in `lib/theme/app_theme.dart`.

See [release activation and complete testing instructions](docs/release-and-testing.md)
for account verification, claims, messaging, saved searches, campus moderation,
notifications, scheduled reminders, photo limits, crash reporting, and CI.

## Automatic university account names

Use **Continue with university Google account** on sign-in or registration to
import the account's name without typing it. This requires Google Workspace
university accounts and the Firebase Google provider plus platform OAuth setup.
See [setup and testing instructions](docs/university-google-sign-in.md).
Email/password registration still requires a manually entered name.

For the current Spark-compatible release, approved staff accounts and phone testing, see [Spark and staff setup](docs/spark-and-staff-setup.md).
