# My Expenses

A personal expense tracker for Android, built with Flutter. Records stay on the phone.

## Get the APK

Every push to `main` builds a new APK. Open **Releases** on this repository and download `my-expenses.apk`. New versions install over the old one and keep your records.

## Private files

The folder `private/` holds the PIN (`pin.json`) and the key that signs the APK (`app-key.jks`). Only add it while this repository is private. An APK is released only when both files are there. Don't replace the key: a new one would force an uninstall, which deletes the records on the phone.

## Run it on a computer

```
flutter create --platforms=android --org com.amhafidh --project-name my_expenses .
flutter run --dart-define=APP_PIN=2468
```

## Test

```
flutter test --update-goldens --dart-define=APP_PIN=2468
```

This also saves pictures of the screens in `test/screens/`.
