# ቤትFinder

ቤትFinder is a Flutter mobile application for finding, listing, and managing real estate in Ethiopia. The app focuses on Ethiopian regions, cities, subcities, and woredas so buyers/renters can filter by real local areas instead of only Addis Ababa.

## Features

- Email sign up and sign in with Supabase Auth.
- Profile setup with name, optional father's name, phone number, email, profile photo, language, theme, and location.
- Buyer/seller intent flow so sellers can access listing tools.
- Ethiopia-aware location selection using region, city/subcity, and woreda data.
- Home, search, favorites, chat, property details, profile, and about screens.
- Property filters for purpose, type, region, city, woreda, bedroom count, and price range.
- Search by property title, location, price, type, purpose, and seller/owner name.
- Seller property posting with house photos, location, price, room counts, furnishing status, floor level, translated descriptions, and contact information.
- Amharic and English localization foundation.
- Custom ቤትFinder app icon and animated splash experience.

## Tech Stack

- Flutter and Dart for the mobile app.
- Riverpod for state management.
- GoRouter for navigation.
- Supabase for authentication, Postgres database, storage, and Edge Functions.
- Brevo SMTP/API for auth-related email delivery.
- Geolocator and Geocoding for device location.
- Image Picker for profile and house photos.
- Google Maps package is included for map-backed screens.

## Project Structure

- `lib/core`: shared settings, theme, routing, widgets, and app setup.
- `lib/features/auth`: email authentication and password reset flow.
- `lib/features/home`: main app shell, tabs, search, chat, profile, and settings UI.
- `lib/features/location`: Ethiopia hierarchy, location detection, and manual location picker.
- `lib/features/profile`: profile details, photo upload, and persistence.
- `lib/features/properties`: listing model, mock data, property details, posting flow, photos, and translation support.
- `lib/l10n`: localization ARB files and generated localization classes.
- `supabase/migrations`: database schema, RLS policies, triggers, and seed data.
- `supabase/functions`: Edge Functions for emails and translation support.
- `assets/data/ethiopia_admin_hierarchy.json`: Ethiopia regions, cities, subcities, and woredas.
- `assets/branding`: ቤትFinder logo and splash assets.

## Local Setup

Install Flutter, Android Studio, Android SDK tools, and a connected Android device or emulator.

Create `env/dev.json` with your local public app configuration:

```json
{
  "SUPABASE_URL": "https://your-project-ref.supabase.co",
  "SUPABASE_ANON_KEY": "your-anon-public-key",
  "BACKEND_URL": "https://your-backend.vercel.app"
}
```

Do not commit service role keys, JWT secrets, SMTP passwords, or Brevo API keys into the app.

Install packages:

```powershell
cd C:\Users\natha\Desktop\BetFinder\betfinder-app
flutter pub get
```

Run code generation for localization:

```powershell
flutter gen-l10n
```

Run the app:

```powershell
flutter run --dart-define-from-file=env/dev.json
```

Run the web version locally:

```powershell
flutter run -d chrome --dart-define-from-file=env/dev.json
```

## Supabase Setup

Link the project and push migrations:

```powershell
cd C:\Users\natha\Desktop\BetFinder\betfinder-app
npx.cmd supabase link --project-ref your-project-ref
npx.cmd supabase db push
```

The atomic role migration adds renter/seller roles, a versioned active role,
and server-side role-switch functions. Existing accounts start in Renter mode
and must explicitly enable Seller mode, verify a phone, and accept seller terms
before seller tools are available.

Deploy Edge Functions after setting secrets in Supabase:

```powershell
npx.cmd supabase secrets set BREVO_SENDER_EMAIL="your-verified-sender@example.com" BREVO_SENDER_NAME="ቤትFinder"
npx.cmd supabase functions deploy send-auth-email
npx.cmd supabase functions deploy send-password-reset --no-verify-jwt
npx.cmd supabase functions deploy translate-text --no-verify-jwt
```

In Supabase Dashboard, configure Auth URL redirects for password reset, for example:

```text
betfinder:///reset-password
```

## Build For Testing

For a debug install on a connected Android phone:

```powershell
flutter run --dart-define-from-file=env/dev.json
```

For a release APK:

```powershell
flutter build apk --release --dart-define-from-file=env/dev.json
```

The release APK will be created under:

```text
build\app\outputs\flutter-apk\app-release.apk
```

For a production web build:

```powershell
flutter build web --release --dart-define-from-file=env/dev.json
```

The web output will be created under:

```text
build\web
```

## Notes

- The app currently includes MVP mock listings while Supabase-backed listing reads are being expanded.
- Seller posting already writes to Supabase `properties` and `property_photos`.
- Email delivery depends on verified Brevo sender settings and correct Supabase function secrets.
- Android may cache launcher icons and native splash assets. If the old icon appears, uninstall the app from the phone and reinstall.
