# Percent & Discount Calculator

A cross-platform Material 3 mobile app for **Android** and **iOS** built with **Flutter**.

## Features

- **Discount Calculator**: Original price, primary discount % (clamped 0–100%), quick presets (`5%`, `10%`, `20%`, `25%`, `30%`, `50%`), optional sequential extra discount %, optional GST/Tax % (`5%`, `12%`, `18%`, `28%` + custom) on the discounted price, live summary readout, currency switcher (`₹ INR` with `en_IN` formatting, `$ USD`, `€ EUR`), Save to History, and Reset.
- **Percentage Calculator**: Live stacked cards for *What is X% of Y?*, *X is what % of Y?* (safe `Y = 0` guard), and *Percentage Increase / Decrease* with absolute difference.
- **History**: Persistent local history via `shared_preferences`, tap to copy result to clipboard, swipe/button delete, and confirmed Clear All dialog.
- **Material 3 Theme**: Teal `#0F766E` palette with Light/Dark/System theme toggle, 48dp+ touch targets, `tabular-nums` alignment, haptic feedback, and custom adaptive `%` launcher icon.

## Building Locally

### Android Release APK
```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
Output APK: `build/app/outputs/flutter-apk/app-release.apk`

### iOS (macOS + Xcode)
```bash
flutter pub get
flutter build ios --release
```
Then open `ios/Runner.xcworkspace` in Xcode, select your Development Team, and run or archive.
