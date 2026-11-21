# CafeQ

CafeQ is a campus food app for Air University. Students and faculty order in the mobile app. Kitchen staff, restaurant owners, and the campus admin use web portals in the same Flutter codebase.

## Features

- Roles: student, faculty, kitchen, owner, and admin. Each role is blocked from the others' routes.
- Cafeterias are food courts. Each one contains restaurants with their own menu, hours, and wait.
- A cart locked to one restaurant, notes, and checkout with optional scheduled pickup.
- Daily token numbers per restaurant, a QR ticket, a live status stepper, and order history.
- Kitchen portal: live lanes, status buttons, camera scan, and a manual token fallback.
- Owner portal: today's orders, revenue, best sellers, peak hours, menu editing, order history, and the kitchen staff list.
- Admin portal: cafeterias, restaurants (including owner assignment), user roles, and campus-wide charts.
- Portal login at `/portal-login`. A wrong role sees a not-authorized page. On a phone, staff are sent to the web portal, and kitchen can still open the scanner.
- In-app "ready" banner and vibration, plus an optional FCM Cloud Function.

## Architecture

```mermaid
flowchart TD
  UI["features: auth, student, kitchen, owner, admin"] --> Providers["providers: Riverpod"]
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

## Kitchen, owner, and admin accounts

The register screen creates students and faculty. Faculty pick **Faculty** and enter an employee ID. Create staff in the Firebase console.

1. Authentication → Add user, with an email and password.
2. Copy that user's UID.
3. Firestore → `users` → add a document whose id is that UID.

| Field | Kitchen | Owner | Admin |
| --- | --- | --- | --- |
| name | Kitchen Spice Route | Owner Spice Route | CafeQ Admin |
| regNo | STAFF | STAFF | STAFF |
| email | the auth email | the auth email | the auth email |
| role | `kitchen` | `owner` | `admin` |
| restaurantId | `rest_main_spice` | `rest_main_spice` | omit |
| createdAt | timestamp | timestamp | timestamp |

`role` must be exactly `kitchen`, `owner`, or `admin`. `restaurantId` must be a restaurant document id from the seed (`rest_main_spice`, `rest_main_grill`, `rest_main_chai`, `rest_central_wok`, `rest_central_grill`, `rest_night_kitchen`, `rest_night_chai`). Leave `restaurantId` off the admin document. An admin can later change roles and assign `restaurantId` from the Users portal, and can set `restaurants/{id}.ownerId` to the owner's UID.

Staff sign in at `/portal-login` (the student login screen links to **Staff portal**). Open that URL in Chrome.

## Seed demo data

Sign in as an **admin**. In a debug build, open the overflow menu on the admin bar and tap **Seed demo data**. That writes 3 cafeterias, 7 restaurants, and a menu for each. One dish is marked sold out. Reseed does not delete orders.

## Web portals on Firebase Hosting

`firebase.json` serves `build/web` and rewrites every path to `index.html`, so portal routes survive a refresh.

```bash
flutter build web
firebase deploy --only hosting
```

The hosted app is the same binary as the phone app. Students and faculty use the phone. Staff use the hosted site. On a phone, a staff login shows a note to open the web portal. Kitchen also gets **Open the scanner**.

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

## Demo script

Use one student phone, one kitchen browser, and one admin browser. Deploy rules and indexes first, then seed as admin.

1. **Admin.** Open `/portal-login`. Seed demo data. On Users, set a kitchen account's role to `kitchen` and its restaurant to Spice Route. Set an owner the same way, then on Restaurants assign that owner's UID.
2. **Student or faculty.** Register in the mobile app. Open Main Mess, choose Spice Route, add a dish, and check out. Note the token and the QR.
3. **Kitchen.** Sign in on the web portal. The ticket lands in New. Move it to Preparing, then Ready. On a phone, use **Open the scanner** instead of the board.
4. **Student.** The ticket stepper moves, and a ready banner appears.
5. **Owner.** Sign in on the web portal. Today shows the order. Menu edits stay on Spice Route. Staff lists the kitchen user.
6. **Kitchen.** Scan the QR or type the token. The ticket becomes collected.

A scheduled pickup stays on the kitchen Upcoming tab until 10 minutes before the chosen time.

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
