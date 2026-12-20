# CafeQ project plan

University Mobile Computing project: a multi-role campus cafeteria app (Flutter + Firebase).

## Assumptions

- Air University registration numbers are 4–20 characters: letters, digits, and hyphens (example `221045`).
- Web and Android in `lib/firebase_options.dart` point at Firebase project `cafeteria-app-85fe3`. iOS, macOS, Windows, and Linux in that file are still `cafeq-demo` placeholders.
- A cart may include up to 3 restaurants. Checkout writes one order per restaurant in a single transaction. Five reads per restaurant stay under Firestore's limit of 20 rule reads per transaction.
- Kitchen, owner, and admin accounts are created in the Firebase console. The app self-registers students and faculty.
- A missing `users/{uid}` document signs the person into a recovery screen with sign-out. It does not invent a role.
- A cafeteria is the physical food court. Each restaurant inside it has its own menu, hours, and staff. Busy level and estimated wait come from public `orderTickets` for that restaurant.
- Token numbers come from `counters/{restaurantId}_{yyyyMMdd}` in the device-local calendar day. Rules compare the token with `getAfter` on that counter, because `get` cannot see the write from the same transaction.
- Scheduled orders stay on the Scheduled page until 10 minutes before `pickupTime`, then they are pinned at the top of New. A client timer re-checks every 15 seconds. Promotion is display logic; status stays `pending`. The wait estimate uses the same 10-minute window.
- Push notifications require the Cloud Function in `/functions`. The in-app ready banner and vibration work without it.
- Demo menu photos are remote URLs. The card shows a themed placeholder if the image fails.
- Alert sound is a generated tone at `assets/sounds/alert.wav`. Replace it with an mp3 at the same path if you want a custom sound (`AssetSource` path is documented in the kitchen service).
- Cafeteria hours are same-day (`openMinutes` < `closeMinutes`). Overnight hours are out of scope.
- Currency is whole Pakistani rupees (no paisa).
- Theme mode is stored with `shared_preferences` (`system`, `light`, or `dark`).

## Phases

- [x] Phase 0: Foundation
  - Dependencies, feature folders, Poppins Material 3 light/dark theme, shared widgets (AppButton, AppTextField, LoadingView, ErrorView, EmptyView, AppCard, AppSnack), and a go_router shell with splash plus auth and role redirect guards. Auth session is a signed-out stub until Phase 1. `google_fonts` is pinned to 6.3.2 because 9.x targets a different Material library. `flutter analyze` clean.
- [x] Phase 1: Authentication and roles
  - AppUser, AuthService (student sign-up, sign-in, sign-out, password reset, live `users/{uid}` session), friendly FirebaseAuthException copy, and screens for splash, login, register, forgot password, missing profile, and session error. Router sends each role to its own home and blocks the other roles. `flutter analyze` clean.
- [x] Phase 2: Cafeterias and menu (student)
  - Cafeteria and MenuItem models, live Firestore streams, student home with greeting and busy-level cards, menu screen with search, category chips, prices in Rs, veg / non-veg tags, and a sold-out overlay. Debug-only overflow menu seeds 3 cafeterias and 12 items each. `flutter analyze` clean.
- [x] Phase 3: Cart, ordering, ticket
  - Single-cafeteria cart with a switch confirmation, quantity controls, notes, cart sheet, and checkout. Orders get a daily token from a Firestore transaction on `counters/{cafeteriaId}_{yyyyMMdd}`, a live status stepper, a QR of the order id, cancel while pending, and an order history tab. `flutter analyze` clean.
- [x] Phase 4: Kitchen display
  - Live New / Preparing / Ready lanes (columns on wide screens, tabs on phones). Cards show the token, items, notes, pickup time, and a ticking elapsed time. Status advances in a transaction. New pending orders, detected from Firestore `docChanges(added)`, play `assets/sounds/alert.wav` and flash a banner. `flutter analyze` clean.
- [x] Phase 5: Notifications
  - Requests notification permission, stores the FCM token on the user document, and shows foreground messages in a banner. A TypeScript Cloud Function in `/functions` sends a push when an order becomes ready. If that function is not deployed, the student order stream still raises the same banner and a vibration. `flutter analyze` clean.
- [x] Phase 6: Advanced features
  - Estimated wait on cafeteria cards and checkout (`active orders × avg prep minutes`). Checkout can schedule a pickup at least 10 minutes ahead and inside cafeteria hours. Kitchen Upcoming tab holds those orders until 10 minutes before pickup, then they show under New. Kitchen scan validates the QR and marks a ready ticket collected, with clear errors for invalid, wrong cafeteria, not ready, and already collected. Camera permission is in the Android manifest. `flutter analyze` clean.
- [x] Phase 7: Admin
  - Admin navigation for Dashboard, Menu, and Cafeterias. Menu items can be added, edited, removed, repriced, and toggled available, with a cafeteria filter. Dashboard charts best sellers, peak hours, and daily orders, plus today’s order count, revenue, and average prep time. `flutter analyze` clean.
- [x] Phase 8: Security, polish, QA
  - `firestore.rules` and `firestore.indexes.json` match the order queries. Unit tests cover token formatting, wait time, and cart totals. README covers setup, staff accounts, seeding, deploy, and a three-device demo. Hero images, image shimmer, pull to refresh, themed snackbars, and light/dark theme were already in place from earlier phases. `flutter analyze` clean.

## Phase 10: Roles and Portals

Students and faculty stay in the ordering app. Kitchen staff, restaurant owners, and the campus admin each get a role-guarded web portal.

- [x] 1. Data model: roles student, faculty, kitchen, owner, admin. Restaurants live inside cafeterias. Menus, orders, and tickets carry restaurantId. Seed is 3 cafeterias with 2–3 restaurants each. Faculty registers with an employee ID. `flutter analyze` clean. Tests passed.
- [x] 2. Student app: cafeteria, then restaurant, then that restaurant's menu. A cart holds one restaurant. Students and faculty cannot open portal routes. `flutter analyze` clean. Tests passed.
- [x] 3. Portals: kitchen board, owner dashboard and menu, admin places and users, portal login, and a phone message that points staff at the web portal. `flutter analyze` clean. Tests passed.
- [x] 4. Firestore rules and indexes for the new roles, with getAfter() on same-transaction checks. `flutter analyze` clean. Tests passed.
- [x] 5. README, plan, and the manual deploy steps. `flutter analyze` clean. Tests passed.

## Phase 10b: Multi-restaurant checkout

A student or faculty cart can hold several restaurants. Checkout writes one order, one ticket, and one daily token per restaurant, sharing an `orderGroupId`. Orders stay separate on the Orders tab.

Firestore allows 20 `get` / `getAfter` calls per transaction, and 10 per document. Each restaurant writes a counter, an order, and a ticket. After each rule reads the user once and calls `getAfter` once, that is 5 reads. Three restaurants use 15 reads, under the limit. Five would use 25 and the transaction would be denied, so checkout is capped at 3.

- [x] 1. Cart: each line stores its restaurant and cafeteria. Summaries group by restaurant with a subtotal and a grand total. A closed restaurant or a sold-out item blocks checkout until it is removed. `flutter analyze` clean. Tests passed.
- [x] 2. Order creation: one transaction writes an order and ticket per restaurant, each with its own token, total, and the shared `orderGroupId`. Rules keep the existing checks and use `getAfter` for same-transaction reads. Students still cannot read another student's orders. No new composite index: the Orders tab still uses `userId` + `createdAt`, and grouping is done in the app. `flutter analyze` clean. Tests passed.
- [x] 3. Orders and ticket: one card per order, newest first, with a "Placed together" label when they share an `orderGroupId`. The ticket shows the real restaurant and cafeteria. Cancel stays per order, pending only. `flutter analyze` clean. Tests passed.
- [x] 4. Kitchen and owner: each restaurant still sees only its own order. Cards and the scan result show the restaurant name. `flutter analyze` clean. Tests passed.
- [x] 5. Tests for the split, the checkout block, and history grouping. There is no rules emulator test. Manual cases are in the README: two orders from one checkout, a bad total denies the whole transaction, another student cannot read them, and each kitchen sees only its own order. `flutter analyze` clean. Tests passed (10).
- [x] 6. README and this plan, including the Firebase setup note for `cafeteria-app-85fe3`. `flutter analyze` clean. Tests passed.

## Phase 10c: Restaurant dashboard

Kitchen and owner share a restaurant portal scoped to `users/{uid}.restaurantId`. The order queue must always show its lanes.

- [x] 0. Bug: the kitchen board shows only the restaurant name. The lanes are built only after the orders query succeeds, and that query is separate from the restaurant-name read used by the app bar. A failed orders listener left the body empty. The failure is now an ErrorView, and the wide row is stretched to the viewport height. `flutter analyze` clean. Tests passed.
- [x] 1. Web portal: order queue, menu, item form, hide/delete, and an owner-only overview. Wide rail, compact bottom bar. `flutter analyze` clean. Tests passed.
- [x] 2. Rules: kitchen and owner manage only their menu; restaurantId and cafeteriaId stay fixed; only owner and admin toggle isOpen. Orders stay forward-only. No new composite index. `flutter analyze` clean. Tests passed.
- [x] 3. Seed items include every menu field the Menu page reads, including an https imageUrl. `flutter analyze` clean. Tests passed.
- [x] 4. Unit tests for price, image URL, queue colours, and role access. There is no rules emulator. Manual cases are README items 15–17. `flutter analyze` clean. Tests passed (14).
- [x] 5. README and this plan. `flutter analyze` clean. Tests passed.

## Phase 11a: Kitchen UI redesign

The kitchen and owner portals share one restaurant shell. Orders, Scheduled, History, and Menu are separate pages. Promotion stays on the device: a 15-second timer moves a scheduled ticket into New 10 minutes before pickup, with no database write. Status stays `pending`.

- [x] 1. Navigation: Orders (New, Preparing, Ready), Scheduled, History, and Menu. The owner also keeps Overview. Scan stays in the app bar. `flutter analyze` clean. Tests passed.
- [x] 2. Automatic promotion and priority: the 10-minute boundary, scheduled orders pinned on New, and the due-in-10-min sound and banner. `flutter analyze` clean. Tests passed.
- [x] 3. Order cards, duration formatting, lane counts, summary chips, and wide columns / narrow tabs. `flutter analyze` clean. Tests passed.
- [x] 4. Unit tests for promotion, sorting, durations, and history filters. Widget test for an empty and a filled Orders page. `flutter analyze` clean. Tests passed (21).
- [x] 5. README and this plan. `flutter analyze` clean. Tests passed.

## Phase 11b: Bug fixes, payments and pickup code

One payment covers a checkout group of up to 3 orders. Kitchen status stays separate from payment status. The pickup code lives in `orderSecrets`, which kitchen and owner cannot read. `get()` sees the database before the write; documents created in the same transaction are checked with `getAfter()`. The secret create adds one `getAfter` and does not read the user, so a checkout is now 6 rule reads per restaurant (18 for 3 restaurants), still under the 20-read transaction limit. `firestore.indexes.json` is unchanged.

- [x] 0. Notice overlay, remove placeOrder logs, average wait from today's collections, completed-strip place label. `flutter analyze` clean. Tests passed (21, then 25 after item 5).
- [x] 1. Pay now and pay at counter, simulated gateway, hide unpaid online orders, block preparing until verified. `flutter analyze` clean. Tests passed.
- [x] 2. Payment screenshot, verification, and rules for proofs and payment status. `flutter analyze` clean. Tests passed.
- [x] 3. Four-digit pickup code, collection dialog, and scan flow. `flutter analyze` clean. Tests passed.
- [x] 4. Unpaid online expiry and refund-pending cancellation. `flutter analyze` clean. Tests passed.
- [x] 5. Unit tests, notice widget test, and manual rules cases. `flutter analyze` clean. 25 tests passed.
- [x] 6. Rules, indexes, README, and this plan. No new composite index. `firestore.indexes.json` is unchanged because proofs and secrets are single-document reads.

## Phase 9: Hardening

- [x] 1. Firestore rules: order totals must match line items, students cannot write `activeOrderCount`, kitchen status changes are forward-only, and busy counts come from `orderTickets`. `flutter analyze` clean. Tests passed.
- [x] 2. Scheduled orders and wait time: count only pending or preparing orders that are due now or within 10 minutes. `flutter analyze` clean. Tests passed.
- [x] 3. Web support: Chrome run, guarded FCM, kitchen scan fallback, sound unlock, wide layouts. `flutter build web` succeeded. `flutter analyze` clean. Tests passed.
- [x] 4. Notifications: open the ticket from a push tap; in-app ready banner still works without the function. `flutter analyze` clean. Tests passed.
- [x] 5. Dashboard: one-shot date-range query with pull to refresh, plus the matching index. The range query uses the automatic single-field `createdAt` index, so no extra composite was added. `flutter analyze` clean. Tests passed.
- [x] 6. Polish: persisted theme, stable `createdAt` sorting, app icon and splash, README. `flutter analyze` clean. Tests passed.
