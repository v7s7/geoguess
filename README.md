# GeoGuess Flags

An iOS-first Flutter geography quiz. Guess countries from their flags, learn capitals, keep a daily streak, and climb ranked leaderboards — fully localized in English and Arabic (RTL).

Gameplay is offline-first: every quiz mode works without a network connection. Online features (accounts, multiplayer, leaderboards, friends) layer on top via Firebase.

## Features

- **Classic quiz** — pick a difficulty, choose the number of answer choices, or switch to text-input mode and type the country name.
- **Capitals mode** — guess the capital city instead of the country.
- **Daily challenge** — one shared puzzle a day, streak tracking, and a shareable result grid.
- **Speed mode** — race the clock for as many correct answers as possible.
- **Continent battles** — themed runs across a single continent.
- **Online 1v1** — real-time multiplayer matches with ELO ratings and ranked tiers.
- **Friends** — add friends, see their stats, and challenge them.
- **Leaderboards** — global and friends rankings.
- **Achievements** — long-term goals across every mode.
- **Daily quests** — rotating objectives that pay out GeoCoins.
- **GeoCoins shop** — earn in-game currency and spend it on cosmetics.

## Tech stack

- [Flutter](https://flutter.dev) (Dart), iOS-first with a shared codebase
- Firebase: Auth, Cloud Firestore, Crashlytics, Analytics
- `provider` for state management, `flutter gen-l10n` for localization (English + Arabic)

## Running the app

```sh
flutter pub get
flutter run
```

iOS requires iOS 15+ and CocoaPods:

```sh
cd ios && pod install
```

Firebase configuration (`lib/firebase_options.dart`, `ios/Runner/GoogleService-Info.plist`) is committed, so no extra setup is needed to build.

If you edit localization files (`lib/l10n/app_en.arb` / `lib/l10n/app_ar.arb`), regenerate the checked-in localizations with:

```sh
flutter gen-l10n
```

## Testing

```sh
flutter test
```

## Release

iOS releases are built and uploaded with:

```sh
scripts/release.sh
```

See `scripts/release.env.example` for the required configuration.

## Data attribution

- Country data (names, capitals, continents, translations) is derived from the [mledoze/countries](https://github.com/mledoze/countries) dataset, licensed under the [Open Database License (ODbL)](https://opendatacommons.org/licenses/odbl/1-0/).
- Flag images are served via [flagcdn.com](https://flagcdn.com).
