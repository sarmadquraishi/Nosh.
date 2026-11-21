# CafeQ

CafeQ is a multi-role campus cafeteria app for Air University. Students order from live menus, kitchens run a ticket board, and admins manage the menu and watch the day. It is a Flutter client on Firebase.

## Features

- Student, kitchen, and admin roles, with routes each role cannot open.
- Live cafeteria cards with a busy badge and an estimated wait.
- Menu search, categories, veg / non-veg tags, and sold-out overlays.
- A cart locked to one cafeteria, notes, and checkout with optional scheduled pickup.
- Daily token numbers, a QR ticket, a live status stepper, and order history.
- Kitchen lanes for Upcoming, New, Preparing, and Ready, with an arrival sound.
- QR scan to collect a ready ticket.
- In-app “ready” banner and vibration, plus an optional FCM Cloud Function.
- Admin dashboard charts, menu editing, and cafeteria hours.

## Architecture

```mermaid
flowchart TD
  UI["features: auth, student, kitchen, admin"] --> Providers["providers: Riverpod"]
  Providers --> Services["services: Firebase only"]
  Services --> Firebase["Auth, Firestore, Cloud Messaging"]
  UI --> Core["core: theme, router, widgets"]
  Providers --> Models["models"]
  Services --> Models
  Services --> Tickets["orderTickets: busy signal"]
  Functions["functions: notify when ready"] --> Firebase
```

Widgets never talk to Firebase. They watch providers. Services own the Firestore reads, writes, and transactions.

## Setup

1. Install Flutter 3.x (Dart 3) and the [FlutterFire CLI](https://firebase.flutter.dev/docs/cli).
2. From this folder, run `flutter pub get`.
3. Replace the placeholder Firebase config. The files `lib/firebase_options.dart` and `android/app/google-services.json` compile, but they point at a dummy project named `cafeq-demo`.
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   Keep the Android application id `edu.airuniversity.cafeq.cafeq`, or change it in `android/app/build.gradle.kts` to match the Firebase Android app.
4. Enable Email/Password sign-in in the Firebase console.
5. Deploy rules and indexes before the first real order (see below). Until the indexes exist, order history and the kitchen board will show a permission or index error from Firestore.

Run the app:

```bash
flutter run
flutter run -d chrome
```

Chrome is for the kitchen board and admin. The browser asks you to tap **Enable sound** before new-order audio can play. The scan screen still opens the camera when the browser allows it, and it always accepts an order id or token by hand. Push taps are Android-only; the web app skips FCM so it does not crash. The in-app ready banner still comes from the order stream.

## Kitchen and admin accounts

The register screen only creates students. Create staff in the Firebase console.

1. Authentication → Add user, with an email and password.
2. Copy that user’s UID.
3. Firestore → `users` → add a document whose id is that UID:

Student fields are written by the app. Staff documents look like this:

| Field | Kitchen | Admin |
| --- | --- | --- |
| name | Kitchen Main Mess | CafeQ Admin |
| regNo | STAFF | STAFF |
| email | the auth email | the auth email |
| role | `kitchen` | `admin` |
| cafeteriaId | `cafe_main_mess` (or `cafe_central`, `cafe_night_bites`) | omit |
| createdAt | timestamp | timestamp |

`cafeteriaId` must match a cafeteria document id. Seed data uses `cafe_main_mess`, `cafe_central`, and `cafe_night_bites`.

## Seed demo data

Sign in as an **admin** (the rules allow only admins to write menus and cafeterias). In a debug build, open the overflow menu on the admin bar and tap **Seed demo data**. That writes 3 cafeterias and 12 dishes each, with prices in PKR. One item is marked sold out.

## Deploy rules, indexes, and functions

Install the Firebase CLI, then from this folder:

```bash
firebase login
firebase use --add
firebase deploy --only firestore:rules,firestore:indexes
```

Deploy rules before the first order. Deploy indexes before the kitchen board, owner dashboard, or staff list. Firestore can take a few minutes to finish building indexes.

`firestore.rules` is the source of truth:

- Signed-in users can read cafeterias, restaurants, and menu items. Only admins write cafeterias and restaurants. An owner can create and edit menu items for their own `restaurantId` and cannot move a dish to another restaurant. Clients cannot change `activeOrderCount`.
- Students and faculty create their own `pending` orders. `total` must equal the sum of `unitPrice * quantity`. The token must match `counters/{restaurantId}_{yyyyMMdd}` after the same transaction (`getAfter`, because `get` cannot see that write).
- The same transaction writes `orderTickets/{orderId}` with only `cafeteriaId`, `restaurantId`, `status`, and `pickupTime`. Rules require that ticket to match the order via `getAfter`.
- Students and faculty can cancel only their own orders, and only while status is `pending`.
- Kitchen staff and the restaurant owner can move orders for their own restaurant forward only: `pending` → `preparing` → `ready` → `collected`.
- Admins can read every order and manage places and user roles. A user cannot change their own `role` or `restaurantId`.
- An owner can read kitchen users for their restaurant. They cannot read other profiles.

### Rules manual checks

The Firebase emulator is not wired into `flutter test`. After `firebase deploy --only firestore:rules`, check these in the console or emulator:

1. Student or faculty create with `total` different from the line sum is denied.
2. Create with quantity `0`, a non-integer quantity, or an empty `items` list is denied.
3. Create with someone else's `userId`, or `status` other than `pending`, is denied.
4. A student write to `cafeterias` or `restaurants` is denied.
5. Cancel of their own `pending` order is allowed, and the matching ticket becomes `cancelled`.
6. Cancel of a `preparing` order, or of another person's order, is denied.
7. Kitchen `pending` → `preparing` → `ready` → `collected` on their restaurant is allowed.
8. Kitchen `pending` → `ready`, or an update to another restaurant's order, is denied.
9. Creating `orderTickets/{id}` without a matching order, or without `restaurantId`, is denied.
10. An owner menu write for a different `restaurantId` is denied. Changing their own `role` is denied.

Composite indexes in `firestore.indexes.json`:

- `orders`: `userId` + `createdAt` desc (order history)
- `orders`: `cafeteriaId` + `createdAt` desc (kept for location queries)
- `orders`: `restaurantId` + `createdAt` desc (kitchen board and owner history)
- `orders`: `restaurantId` + `createdAt` asc (owner dashboard date range)
- `users`: `restaurantId` + `role` (owner staff list)

The campus-wide admin dashboard uses a `createdAt` range on the single `createdAt` field. Firestore builds that index automatically.

Push still needs the function:

```bash
cd functions
npm install
npm run build
cd ..
firebase deploy --only functions
```

The Cloud Function `notifyOrderReady` sends a push when `status` becomes `ready`. The app still shows an in-app banner and vibrates if the function is not deployed. The function reads `users/{uid}.fcmToken`.

## App icon and splash

The mark is an orange rounded square with a white cup, generated by `tool/make_icon.dart` into `assets/branding/cafeq_icon.png`. Launcher icons and the native splash are already generated for Android and web. To redraw them:

```bash
dart run tool/make_icon.dart
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

The in-app splash is still the animated CafeQ screen after the native splash.

## Alert sound

New kitchen orders play `assets/sounds/alert.wav` (a short generated tone). To use your own file, replace that wav and keep the asset path. `audioplayers` loads it with `AssetSource('sounds/alert.wav')`.

## Demo script (three devices)

Use one student phone, one kitchen tablet, and one admin phone or laptop. Deploy rules and indexes first, then seed as admin.

1. **Admin.** Sign in. Seed demo data. Open Dashboard and leave it visible.
2. **Student.** Register with a name, registration number, email, and password. Open Main Mess, add two dishes, open the cart, and check out for as soon as possible. Note the large token and the QR.
3. **Kitchen.** Sign in as the Main Mess kitchen user. The new ticket should land in New, with a sound and a banner. Move it to Preparing, then Ready.
4. **Student.** The ticket stepper moves, and a ready banner appears (vibration on a phone). Push appears only after the function is deployed and the student has granted notification permission.
5. **Kitchen.** Open the scan action, scan the student’s QR, and confirm the success animation. The ticket becomes collected.
6. **Admin.** Refresh the dashboard. Today’s orders and revenue include that ticket. Edit a price on Menu, then show the student menu updating live.

A scheduled pickup (at least 10 minutes ahead, inside cafeteria hours) stays on the kitchen Upcoming tab until 10 minutes before the chosen time, then moves to New.

## Tests

```bash
flutter analyze
flutter test
flutter build apk --debug
```

## Known limitations

- Placeholder Firebase options will not sign in until `flutterfire configure` replaces them.
- Order history and the kitchen board need the composite indexes deployed.
- Push delivery needs the Cloud Function, a real `google-services.json`, and notification permission. The in-app banner does not.
- Busy level reads `orderTickets`, not `cafeterias.activeOrderCount`. Orders placed before that collection existed are missing from the badge until a new order writes a ticket.
- Token dates use the device’s local calendar. A kitchen device and a student device in different time zones can disagree around midnight.
- Cafeteria hours cannot cross midnight.
- Theme mode is saved on the device with shared preferences.
- Demo photos need a network. A failed image shows the placeholder.
- Reseeding does not delete existing orders or tickets.
- The alert file is a beep, not a branded sound.
- Google Fonts loads Poppins on first launch, then caches it.
