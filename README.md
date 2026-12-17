# AniConnect Bicol (Android, Flutter + Supabase)

MVP of the agricultural marketplace from the blueprint: producers list harvests/catch,
buyers discover them and send order requests, producers accept/ready, buyers confirm receipt.
Inventory is reserved automatically on acceptance.

## What is included
- Registration/login with roles: buyer, farmer, fisherman, cooperative (role-based navigation)
- Producer: dashboard, add listing with photo, adjust stock, hide/remove, incoming orders
  (accept / reject / ready / cancel)
- Buyer: marketplace with search, category chips, filters (municipality, max price,
  verified only), listing detail with minimum-order validation, order tracking,
  cancel, confirm received
- Notifications list (created by database triggers on order events)
- Supabase schema with Row Level Security, price lock, non-negative inventory,
  enforced order status transitions (`supabase/schema.sql`)

- Suppliers tab: OpenStreetMap map with a marker per municipality showing active listing
  counts, tap to see producers/listings and jump to the filtered marketplace
- Price monitor (chart icon in the Market tab): reference prices with source and date,
  plus a separate "marketplace prices" tab averaged from current listings

- Admin app (sign in with an account whose role is `admin`): platform overview (producers,
  buyers, active listings, orders, completion rate, orders by municipality, most listed
  commodities), verify/revoke accounts, hide/restore/remove listings, and add reference
  prices (a source is required)

- Order chat (live, one conversation per order, with a notification to the other party)
- Buyer reviews (1-5 stars, only after a completed order, one per order) and supplier
  ratings shown on listing pages
- Producer sales reports: total recorded sales, monthly totals, best-selling products
- Report a listing (buyers); reports are stored in the `reports` table

- Push notifications (optional, FCM): the app registers each device and a Supabase Edge
  Function pushes every new in-app alert. Without Firebase set up, the app still works
  with in-app alerts only.
- Admin Reports screen (Listings tab > Reports): hide a reported listing, resolve or dismiss

- Supplier profile pages (rating, completed orders, current listings, reviews) and favorite
  suppliers (heart icon; favorites list in the Suppliers tab). Favoriting a supplier means you
  are alerted when they post a new listing.
- Edit an existing listing (My Products > menu > Edit details)
- Low-stock and sold-out alerts for producers
- Listing pages compare the producer's price with the latest matching reference price
  (matched by exact product name and unit); the price monitor shows up/down changes
- Offline browsing: the last loaded marketplace is saved on the phone and shown (with a
  banner) when there is no connection; search and filters work on the saved copy

## Not yet included
Multi-item orders (one product per order for now), showing push alerts while the app is
open (they appear in the Alerts tab), opening the related order when a push is tapped,
cooperative member management.

## Setup
1. Create a Supabase project. In the SQL editor, run `supabase/schema.sql`, then
   `supabase/002_map_and_prices.sql` (map coordinates, supply summary, price records), then
   `supabase/003_chat_reviews.sql` (chat, reviews, reports), then `supabase/004_push.sql`
   (device tokens, only needed for push), then `supabase/005_favorites_stock.sql`
   (favorites, supplier summary, stock alerts).
2. (Dev convenience) Auth > Providers > Email: disable "Confirm email" while testing.
3. Install Flutter (3.22+), then in this folder generate the Android platform files:
   ```
   flutter create . --org com.aniconnect --project-name aniconnect_bicol --platforms android
   flutter pub get
   ```
   `flutter create .` keeps the existing `lib/` and `pubspec.yaml`.
4. Add internet access for release builds (maps and Supabase need it) in
   `android/app/src/main/AndroidManifest.xml`, above `<application>`:
   `<uses-permission android:name="android.permission.INTERNET"/>`
5. Run:
   ```
   flutter run --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
               --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-KEY
   ```
6. Build an APK:
   ```
   flutter build apk --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
   ```
   Use the **anon** key only. Never put the service-role key in the app.

## Make an admin
Sign up normally, then run in the SQL editor:
`update profiles set role = 'admin' where id = '<user uuid>';`
Log in again and the app opens the admin screens. Admins verify producers in the
Accounts tab.

## Notes
- Prices in listings are producer-submitted marketplace prices, not official reference prices.
- Producers enter a public pickup point, never a home address.
- This code was written without a Flutter SDK in the build environment, so it has not been
  compiled or run. Expect to fix small compile errors on first `flutter run`.

## Reference prices
The `price_records` table starts empty on purpose: enter figures only from a real source
(for example DA price monitoring) using the insert example at the bottom of
`002_map_and_prices.sql`. Only admins can write to it. Municipality marker coordinates are approximate.

## Push notifications setup (optional)
1. Firebase console: create a project, add an Android app with package name
   `com.aniconnect.aniconnect_bicol` (or the one you used with `flutter create --org`),
   download `google-services.json` into `android/app/`.
2. Apply the Google services Gradle plugin as shown in the Firebase "Add Firebase to your
   Android app" step for your Flutter version (new templates: `android/settings.gradle`
   plugins block and `android/app/build.gradle`).
3. Add to `AndroidManifest.xml` above `<application>` (Android 13+ alerts):
   `<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>`
4. Firebase console > Project settings > Service accounts > generate a private key (JSON).
5. Deploy the function and set its secrets (Supabase CLI):
   ```
   supabase functions deploy send-push --no-verify-jwt
   supabase secrets set FIREBASE_SERVICE_ACCOUNT="$(cat service-account.json)" WEBHOOK_SECRET=<long random string>
   ```
6. Supabase dashboard > Database > Webhooks > create: table `notifications`, event INSERT,
   target the `send-push` Edge Function, header `x-webhook-secret: <same string>`.
Keep the service-account JSON out of the app and out of version control.
The function was written without a Deno/Firebase environment to test in, so check
its logs (Supabase > Edge Functions > send-push > Logs) on first use.

## Build without installing Flutter (GitHub Actions)
1. Create a GitHub repository and push this folder to its `main` branch.
2. Repo > Settings > Secrets and variables > Actions: add `SUPABASE_URL` and `SUPABASE_ANON_KEY`
   (anon key only).
3. Actions tab > "Build APK" > Run workflow. It generates the Android files, runs
   `flutter analyze`, builds a release APK and attaches it to the run as `aniconnect-bicol-apk`.
4. If `flutter analyze` reports errors, paste them to Claude and they can be fixed in one pass.
   This code has never been compiled, so a first round of small fixes is likely.
The APK is signed with Flutter's debug key, which is fine for testing on your own phone. A Play Store
release needs your own upload keystore.

Note: `flutter create .` also generates a sample `test/widget_test.dart` that does not match this
app (it references `MyApp`). If you build locally, delete the `test/` folder or replace the test.
