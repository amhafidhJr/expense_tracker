# My Finance

A personal finance app for Android, built with Flutter: expenses, income, loans, bills to pay, receipts and notes. Records stay on the phone.

![My Finance: front page, notes, an expense with its receipt and loans](docs/screens.png)

The pictures show sample data.

## Get the APK

Every push to `main` builds a new APK. Open **Releases** on this repository and download `my-finance.apk`. New versions install over the old one and keep your records.

## PIN

The first PIN is 1212. Change it in Settings. The PIN is kept on the phone only. There is no way to recover a forgotten PIN.

## Signing key

The APK is signed with a key kept in the repository secret `APP_KEY`. Without the secret, a build stays a draft release until it is signed. Never put the key in the code. Don't replace it: a new key would force an uninstall, which deletes the records on the phone.

## Run it on a computer

```
flutter create --platforms=android --org com.amhafidh --project-name my_expenses .
flutter run
```

## Test

```
flutter test --update-goldens
```

This also saves pictures of the screens in `test/screens/`.
