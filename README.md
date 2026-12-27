# CDL Pro

# flutter_native_splash comand
flutter pub run flutter_native_splash:create

# watch build script comand
> dart run build_runner watch --delete-conflicting-outputs

# run build script comand
> dart run build_runner build --delete-conflicting-outputs

# Description
>For now this project has only base templates 

>when building or running application use `--release` or `--debug` tags

## ⚠️ run project with flavors `dev`, `prod`
```
flutter run --release -t lib/main_prod.dart --flavor prod
```
```
flutter run --release -t lib/main_dev.dart --flavor dev
```

## ⚠️ build APK with flavors `dev`, `prod`
```
flutter build apk --release -t lib/main_prod.dart --flavor prod  
```
```
flutter build apk --release -t lib/main_dev.dart --flavor dev  
```

## ⚠️ build APPBUNDLE with flavors `dev`, `prod`
```
flutter build appbundle --release -t lib/main_prod.dart --flavor prod  
```
```
flutter build appbundle --release -t lib/main_dev.dart --flavor dev  
```

### run localize gen script
> dart run easy_localization:generate -S assets/translations -O lib/generated -f json && dart run easy_localization:generate -S assets/translations -f keys -o locale_keys.g.dart



### run flutter launcher icons
>dart run flutter_launcher_icons

### run flutter launcher icons
>dart run flutter_native_splash:create




## Rive widget tests

After `flutter pub get`, prepare the native library for the host running the
tests. On macOS run the following commands. For Linux or Windows replace
`macos` with `linux` or `windows`.

```sh
dart run rive_native:setup --platform macos
flutter test
```

## Optional update reminders

Increase the Flutter version and build number for each store release. Android
uses Google Play In-App Updates to check the version code offered to this
installation. iOS checks Apple's lookup service using the device region and
compares the published version with PackageInfo. No release JSON edits are
needed. Local builds do not trigger prompts for other users.

The legacy version.json remains for clients that compare versions by inequality.
Its null latest_version suppresses false prompts once published on main.
Those binaries cannot use the new store checks until updated.

The client checks when Home becomes active, at most once every 12 hours
per running session. Dismissing a prompt or opening the store pauses that
release's reminder for seven days on the device. A newer release is eligible
at the next check. The app remains usable offline.
