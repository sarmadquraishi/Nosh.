# CafeQ

CafeQ is a campus food app for Air University. Students and faculty order in the mobile app. Kitchen staff, restaurant owners, and the campus admin use web portals in the same Flutter codebase.

## Features

- Roles: student, faculty, kitchen, owner, and admin. Each role is blocked from the others' routes.
- Cafeterias are food courts. Each one contains restaurants with their own menu, hours, and wait.
- A cart can hold dishes from up to 3 restaurants, plus a note for the kitchens. Checkout writes one order per restaurant, with its own token. The same pickup time applies to all of them. The Orders tab keeps those orders separate.
- Daily token numbers per restaurant, a QR ticket, a live status stepper, and order history. A scheduled pickup stays on the kitchen Scheduled page until 10 minutes before the chosen time, then it moves to the top of New. That move is display-only: the app re-checks every 15 seconds and does not write the order.
- Kitchen and owner portal: Orders (New, Preparing, Ready), Scheduled, History, and Menu. The owner also gets Overview and the open/closed switch. A wide window uses a side rail. A narrow window uses a bottom bar. Scan stays in the app bar.
- Owner portal: today's orders, revenue, best sellers, the open/closed switch, menu editing, and the same order queue as the kitchen.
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
3. Web and Android are already configured for Firebase project `cafeteria-app-85fe3` in `lib/firebase_options.dart` and `android/app/google-services.json`. iOS, macOS, Windows, and Linux in `lib/firebase_options.dart` are still the `cafeq-demo` placeholders. Run `flutterfire configure` before those platforms can sign in.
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
- Students and faculty create their own `pending` orders. `total` must equal the sum of `unitPrice * quantity`. The token must match `counters/{restaurantId}_{yyyyMMdd}` after the same transaction (`getAfter`, because `get` cannot see that write). A new order must also include `orderGroupId`, `restaurantName`, and `cafeteriaName`. Those three fields cannot be changed later.
- One checkout writes up to 3 orders in a single transaction. Each order has its own total and token. They share one `orderGroupId`. The same transaction writes each counter, each `orderTickets/{orderId}` document, and each `orderSecrets/{orderId}` document. The order rule calls `getAfter` on the counter, and the ticket and secret rules each call `getAfter` on the order. The secret create does not read the user. With the user-profile reads on the other writes, that is 6 rule reads per restaurant. A transaction allows 20, so 3 restaurants (18 reads) is the cap.
- The same transaction writes `orderTickets/{orderId}` with only `cafeteriaId`, `restaurantId`, `status`, and `pickupTime`. Rules require that ticket to match the order via `getAfter`.
- Each order stores `paymentMethod` (`online` or `counter`) and `paymentStatus` (`unpaid`, `awaiting_verification`, `verified`, `rejected`, `cash_due`, or `cash_received`). Pay at counter starts at `cash_due`. Pay now starts at `unpaid` and is hidden from the kitchen until the student uploads a screenshot and the status becomes `awaiting_verification`. Kitchen can move an online order to `preparing` only after `verified`.
- `paymentProofs/{orderGroupId}` holds the screenshot as base64. Only the student who owns the orders can create or replace it. Admin, that student, and kitchen or owner whose `restaurantId` is in `restaurantIds` can read it.
- `orderSecrets/{orderId}` stores the 4-digit `pickupCode`. The student can read only their own. Kitchen and owner cannot read it. Marking `collected` is allowed only when the typed `enteredPickupCode` equals `get(orderSecrets/{orderId}).pickupCode` (the secret already exists, so this is `get`, not `getAfter`), the order is `ready`, payment is `verified` or `cash_received` (a counter order may move `cash_due` to `cash_received` in that same write), and the kitchen belongs to the order's restaurant.
- Students and faculty can read only their own orders. They can cancel only their own orders, and only while status is `pending`. Cancelling a verified online order must set `refundNote` to `refund pending`. Cancelling one order does not cancel the others from the same checkout.
- Kitchen staff and the restaurant owner can move orders for their own restaurant forward only: `pending` → `preparing` → `ready`. `collected` is a separate write that checks the pickup code. Orders placed before payment fields existed are treated as counter and cash received for preparing. They still need a pickup secret before they can be collected.
- Admins can read every order and manage places and user roles. A user cannot change their own `role` or `restaurantId`.
- Kitchen staff and the owner can create, update, and delete `menuItems` only when `restaurantId` is their own. `name` must be non-empty, `price` must be an integer of zero or more, and `restaurantId` and `cafeteriaId` cannot change after the dish is created. A new dish's `cafeteriaId` must match that restaurant. Students and faculty can read the menu and cannot write it. Admin keeps full menu access, still without moving a dish to another restaurant.
- Only an owner (for their own restaurant) or an admin can change `restaurants/{id}.isOpen`. An owner update that touches any other field is denied.
- An owner can read kitchen users for their restaurant. They cannot read other profiles.

### Rules manual checks

The Firebase emulator is not wired into `flutter test`. After `firebase deploy --only firestore:rules`, check these in the console or emulator:

1. Student or faculty create with `total` different from the line sum is denied.
2. Create with quantity `0`, a non-integer quantity, or an empty `items` list is denied.
3. Create with someone else's `userId`, or `status` other than `pending`, is denied.
4. A student write to `cafeterias` or `restaurants` is denied.
5. Cancel of their own `pending` order is allowed, and the matching ticket becomes `cancelled`.
6. Cancel of a `preparing` order, or of another person's order, is denied.
7. Kitchen `pending` → `preparing` → `ready` on their restaurant is allowed for a counter order. `collected` is allowed only with the matching pickup code (see 22).
8. Kitchen `pending` → `ready`, or an update to another restaurant's order, is denied.
9. Creating `orderTickets/{id}` without a matching order, or without `restaurantId`, is denied.
10. An owner menu write for a different `restaurantId` is denied. Changing their own `role` is denied.
11. A checkout with two restaurants creates two orders and two tickets. Each `tokenNo` matches that restaurant's counter, both orders share `orderGroupId`, and another student cannot read either order.
12. A create that omits `orderGroupId`, or whose `total` does not match that order's own lines, is denied. The transaction writes neither order.
13. An update that changes `orderGroupId`, `restaurantName`, or `cafeteriaName` is denied.
14. The kitchen for restaurant A does not see restaurant B's order from the same checkout.
15. A kitchen user creates a menu item for their own `restaurantId` with a non-empty name and an integer price. Allowed. The same create for another restaurant, or an update that changes `restaurantId` or `cafeteriaId`, is denied.
16. A kitchen user updates `restaurants/{id}.isOpen`. Denied. The owner updates only `isOpen` on their restaurant. Allowed. An owner update that also changes the restaurant name is denied.
17. A student still cannot write `menuItems`, and can still read them.
18. An online order created as `unpaid`, or a counter order created as `cash_due`, is allowed. An online order created as `cash_due`, or a counter order created as `unpaid`, is denied.
19. The student sets `awaiting_verification` from `unpaid` or `rejected` while status stays `pending`. Allowed. The student setting `verified` is denied.
20. Kitchen or owner of that restaurant sets `verified` or `rejected` from `awaiting_verification`. Allowed. Setting `verified` from `unpaid`, or deciding payment for another restaurant, is denied.
21. Kitchen `pending` → `preparing` on an online order is denied until `paymentStatus` is `verified`. After verification it is allowed.
22. `collected` with the wrong `enteredPickupCode`, while the order is not `ready`, while an online payment is not `verified`, or while counter cash is still `cash_due` and is not being set to `cash_received`, is denied. Kitchen and owner cannot read `orderSecrets`. The student can read only their own.
23. The student creates `paymentProofs/{orderGroupId}` for their own online orders. Another student cannot read it. Kitchen whose `restaurantId` is in `restaurantIds` can read it. A kitchen for a restaurant that is not in that list cannot.
24. Cancel of a verified online `pending` order is allowed only when `refundNote` becomes `refund pending`. Cancel of an unpaid order must leave `refundNote` unchanged.

Composite indexes in `firestore.indexes.json` are unchanged. Payment proofs and pickup secrets are single-document reads, so they do not need a new composite index.

- `orders`: `userId` + `createdAt` desc (order history)
- `orders`: `cafeteriaId` + `createdAt` desc (kept for location queries)
- `orders`: `restaurantId` + `createdAt` desc (kitchen board and owner history)
- `orders`: `restaurantId` + `createdAt` asc (owner dashboard date range)
- `users`: `restaurantId` + `role` (owner staff list)

The campus-wide admin dashboard uses a `createdAt` range on the single `createdAt` field. Firestore builds that index automatically. Grouping a checkout on the Orders tab does not add a query: the app uses the existing `userId` + `createdAt` index and keeps orders with the same `orderGroupId` next to each other on the device.

Push still needs the function:

```bash
cd functions
npm install
npm run build
cd ..
firebase deploy --only functions
```

The Cloud Function `notifyOrderReady` sends a push when `status` becomes `ready`. The app still shows an in-app banner and vibrates if the function is not deployed. The function reads `users/{uid}.fcmToken`.

## Payments and pickup codes

Checkout offers **Pay now** and **Pay at counter**. One choice covers every order in the group.

Pay at counter reaches the kitchen immediately with a "Cash due Rs X" badge. The counter confirms cash in the collect dialog.

Pay now opens a simulated gateway (`SimulatedPaymentService`). Test values:

| Method | Succeeds | Declines |
| --- | --- | --- |
| Card | `4242424242424242` | `4000000000000002` |
| JazzCash or Easypaisa | `03001234567` | `03000000000` |

Any other 16-digit card is rejected. Expiry must be a future `MM/YY`, the CVV must be 3 digits, and the name must be at least 2 characters. Wallet numbers must match `03` plus 9 digits. After a successful charge the student attaches a screenshot. The image is resized to 1280px and compressed under 300 KB, then stored as base64 on `paymentProofs/{orderGroupId}`. The orders become `awaiting_verification` and show a Payment check badge. Kitchen or owner can verify or reject. A rejection lets the student upload again from the ticket. Unpaid online orders stay off the kitchen and owner queues and are cancelled after 10 minutes.

The ticket shows the QR and the 4-digit code with the text "Give this code to the counter when collecting". Mark collected, whether from the board or from the scanner, asks for that code. A scan only opens the order. Five wrong codes lock that order's dialog for 60 seconds on this device. A production system should enforce the lockout with a Cloud Function. The rules still reject a wrong code on every attempt, including during the lockout.

Owner and admin revenue counts only `verified` and `cash_received` orders that are not cancelled. Cancelling a verified online order while it is still pending writes `refund pending`.

## App icon and splash

The mark is an orange rounded square with a white cup, generated by `tool/make_icon.dart` into `assets/branding/cafeq_icon.png`. Launcher icons and the native splash are already generated for Android and web. To redraw them:

```bash
dart run tool/make_icon.dart
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

The in-app splash is still the animated CafeQ screen after the native splash.

## Alert sound

New kitchen orders play `assets/sounds/alert.wav` (a short generated tone). The same sound plays when a scheduled order is promoted, with the banner "Scheduled order 0xx is due in 10 min". To use your own file, replace that wav and keep the asset path. `audioplayers` loads it with `AssetSource('sounds/alert.wav')`.

## Demo script

Use one student phone, one kitchen browser, and one admin browser. Deploy rules and indexes first, then seed as admin.

1. **Admin.** Open `/portal-login`. Seed demo data. On Users, set a kitchen account's role to `kitchen` and its restaurant to Spice Route. Set an owner the same way, then on Restaurants assign that owner's UID.
2. **Student or faculty.** Register in the mobile app. Open Main Mess, add a dish from Spice Route, then add a dish from Grill Counter. The cart shows a subtotal for each restaurant and a grand total. Choose **Pay at counter**. The Orders tab shows two cards, each with its own token, both labeled **Placed together**. Open each card for its QR and its 4-digit pickup code.
3. **Kitchen.** Sign in on the web portal as the Spice Route kitchen. Orders shows New, Preparing, and Ready, even when they are empty, plus chips for the queue, average wait, and completed today. The Spice Route card shows Cash due. Only that restaurant's order is in New. Scheduled lists future pickups by hour. History lists collected and cancelled tickets for today, yesterday, or the last 7 days. Open Menu, change a price, and hide a dish. A Grill Counter kitchen, signed in separately, sees only the Grill Counter order. Move a ticket to Preparing, then Ready.
4. **Student.** The ticket stepper moves, and a ready banner appears. Read the 4-digit code to the counter.
5. **Owner.** Sign in on the web portal. Overview revenue includes this cash order only after it is collected and marked cash received. Orders shows the same Spice Route ticket. Menu edits stay on Spice Route. Open Payment check on an online order to verify the screenshot.
6. **Kitchen.** Press Mark collected, or scan the QR, or type the token. The dialog asks for the 4-digit code. For a counter order, tick Cash received. The wrong code is rejected. The right code marks the ticket collected.

To try Pay now, check out with card `4242424242424242`, any future expiry, any 3-digit CVV, and a name. Upload a screenshot. The kitchen sees Payment check and cannot press Start preparing until Verify payment. Card `4000000000000002` declines and does not create an order. Leave an unpaid online checkout without a screenshot and it disappears from the kitchen and cancels after 10 minutes.

A scheduled pickup stays on the Scheduled page until 10 minutes before the chosen time. It then appears at the top of New with a SCHEDULED badge. Enable sound in the browser first if you want the due-in-10-min alert.

## Tests

```bash
flutter analyze
flutter test
flutter build apk --debug
```

## Known limitations

- Web and Android use Firebase project `cafeteria-app-85fe3`. iOS, macOS, Windows, and Linux in `lib/firebase_options.dart` are still `cafeq-demo` placeholders and will not sign in until `flutterfire configure` replaces them.
- A checkout can include at most 3 restaurants. Firestore allows 20 security-rule document reads in one transaction, and this checkout uses 6 per restaurant.
- Orders placed before pickup secrets existed cannot be marked collected, because the rules compare the typed code with `orderSecrets`.
- The five-attempt lockout lives on the device. Deploy a Cloud Function before relying on it in production.
- Payment screenshots are base64 documents, not Firebase Storage. A 300 KB image becomes about 400 KB of text.
- Average wait uses orders collected today. Older test orders no longer stretch it. The chip shows "-" when none have been collected today.
- Order history and the kitchen board need the composite indexes deployed. Multi-restaurant checkout, payments, and pickup codes also need the current `firestore.rules` deployed. Until then a checkout is denied.
- Orders placed before `orderGroupId` existed still appear as their own cards. They do not show **Placed together**.
- Push delivery needs the Cloud Function, a real `google-services.json`, and notification permission. The in-app banner does not.
- Busy level reads `orderTickets`, not `cafeterias.activeOrderCount`. Orders placed before that collection existed are missing from the badge until a new order writes a ticket.
- Token dates use the device’s local calendar. A kitchen device and a student device in different time zones can disagree around midnight.
- Cafeteria hours cannot cross midnight.
- Theme mode is saved on the device with shared preferences.
- Demo photos need a network. A failed image shows the placeholder.
- Reseeding does not delete existing orders or tickets.
- The alert file is a beep, not a branded sound.
- Google Fonts loads Poppins on first launch, then caches it.
