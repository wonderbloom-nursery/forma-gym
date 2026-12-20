# Forma Gym — Android app

Download link the app updates itself from:

- APK: https://wonderbloom-nursery.github.io/forma-gym/FormaGym.apk
- Manifest the app checks on launch: https://wonderbloom-nursery.github.io/forma-gym/update.json

`app/` holds the Flutter source of the published build (version in `app/pubspec.yaml`,
versionCode mirrored in `app/lib/updater.dart`). `.github/workflows/build-apk.yml`
builds the release APK on every push to `app/` and publishes it to the Pages root.

Signing uses `app/android/key.properties` and `app/android/app/forma-release.jks`.
Keep both, or the next APK cannot install over this one.

Backend: Supabase project bjiussdbqrurfqzfklez (tables and RPCs, see `app/lib/api.dart`).
