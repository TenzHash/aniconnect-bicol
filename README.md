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

## Not yet included (blueprint "Next" items)
Admin dashboard (admins are set via SQL), price monitor, supplier map, messaging,
reviews, FCM push, producer sales reports, multi-item orders.

## Setup
1. Create a Supabase project. In the SQL editor, run `supabase/schema.sql`.
2. (Dev convenience) Auth > Providers > Email: disable "Confirm email" while testing.
3. Install Flutter (3.22+), then in this folder generate the Android platform files:
   ```
   flutter create . --org com.aniconnect --project-name aniconnect_bicol --platforms android
   flutter pub get
   ```
   `flutter create .` keeps the existing `lib/` and `pubspec.yaml`.
4. For photo picking, no extra Android permission is needed on modern Android.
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
`update profiles set role = 'admin' where id = '<user uuid>';` (verify producers by setting
`verified = true` the same way until the admin screen exists.)

## Notes
- Prices in listings are producer-submitted marketplace prices, not official reference prices.
- Producers enter a public pickup point, never a home address.
- This code was written without a Flutter SDK in the build environment, so it has not been
  compiled or run. Expect to fix small compile errors on first `flutter run`.
