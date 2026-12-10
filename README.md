# MuslimSalat for iPhone and iPad

Prayer times, adhan alerts and Qibla for iPhone and iPad, with widgets, a Live Activity and a month of times offline. It uses your local mosque's timetable by default.

Part of [MuslimSalat](https://muslimsalat.com). Built with Swift and SwiftUI. The Apple Watch app ships inside this app.

| | | | | |
|:-:|:-:|:-:|:-:|:-:|
| <img src="store/screenshots/01-today.png" width="160" alt="Today"> | <img src="store/screenshots/02-qibla.png" width="160" alt="Qibla"> | <img src="store/screenshots/03-ramadan.png" width="160" alt="Ramadan"> | <img src="store/screenshots/04-alerts.png" width="160" alt="Alerts"> | <img src="store/screenshots/05-settings.png" width="160" alt="Settings"> |

| | |
|:-:|:-:|
| <img src="store/screenshots/ipad/06-today-landscape.png" width="480" alt="iPad, Today in landscape"> | <img src="docs/widgets/widgets-day.png" width="360" alt="Home Screen widgets"> |

## Features

- **Today** with the next prayer, a live countdown and the day drawn as an arch, Jumu'ah on Fridays, and the Gregorian and Hijri date
- **Month view** of the saved days, and a **Share** button that sends a link to the times on the website
- **Alerts** for each prayer: adhan, chime, vibrate, silent or off, plus an optional reminder before the prayer. Fajr has its own adhan recording
- **Ramadan mode** that switches on by itself: Suhoor reminder, Imsak and Iftar
- **Local mosque times** by default, or any calculation method and Asr setting you choose
- **Qibla** with the astrolabe dial, true north and a haptic when you face the Kaaba
- **Widgets**: "Prayer times" and "Astrolabe" on the Home Screen, Lock Screen widgets, and a Live Activity with a Dynamic Island countdown
- **iPad** layout with two columns and a "Coming days" table
- **Works offline**, with no account, ads or tracking. Optional tips in Settings unlock nothing

## Getting started

### Requirements

- A Mac with Xcode 16 or later (the project uses Xcode's folder-based project format)
- An iOS 17 or later simulator or device
- The [Apple Watch repo](https://github.com/MuslimSalat/muslimsalat-apple-watch), because this project builds the watch app and embeds it in the iPhone app

### Build and run

Clone both repos into the same folder. The watch repo must be in a folder named `apple-watch`:

```bash
git clone https://github.com/MuslimSalat/muslimsalat-ios.git
git clone https://github.com/MuslimSalat/muslimsalat-apple-watch.git apple-watch
open muslimsalat-ios/MuslimSalat.xcodeproj
```

In Xcode, choose the `MuslimSalat` scheme and an iPhone or iPad simulator, then press Run. The scheme uses `Config/Tips.storekit`, so the tips screen works in the simulator without App Store Connect.

Signing is automatic and no team is set. The simulator needs nothing more. To run on a real device, pick your own team under Signing & Capabilities for each target. You will probably need to change the bundle identifiers (`com.muslimsalat.app…`) and the App Group (`group.com.muslimsalat.app`) to ones your team can register.

Debug builds read a few environment variables (set them in the scheme under Run > Arguments; see `App/Model/Demo.swift`):

- `MS_DEMO=today|fresh|ramadan|offline|shared` loads sample data, and `MS_NOW=2026-12-06T12:40:00Z` fixes the clock
- `MS_GALLERY=1` shows every widget at its real size, and `MS_TIPS_PREVIEW=1` shows the tips screen
- `MS_BASE_URL=http://localhost:8080` points the app at a local server

### Run the tests

```bash
swift test --package-path MuslimSalatKit
```

That runs the unit tests of the shared package on your Mac. In Xcode, Product > Test runs those tests and the UI tests in `UITests/` on the simulator you picked. `UITests/StoreScreenshots.swift` also writes the App Store screenshots when `TEST_RUNNER_MS_SHOTS_DIR` is set.

Release builds are made and signed by the maintainers with `tools/release.sh`. You never need it to build or contribute.

## Project structure

```
App/             iPhone and iPad app: SwiftUI views, model, alerts, adhan, Live Activity, tips
Widgets/         Home Screen and Lock Screen widgets, Live Activity views
MuslimSalatKit/  Swift package. MuslimSalatKit: API client, cache, alert scheduling, Hijri, Qibla
                 (no UI, with unit tests). MuslimSalatUI: the look shared by the app and widgets
Shared/          Fonts and images used by the app and widgets
UITests/         UI tests and the store screenshot generator
Config/          Info.plists, entitlements, StoreKit test file
design/          Sources for the design boards in docs/design
store/           App Store screenshots
tools/           Release script and asset helpers
```

## How it works

Prayer times come from the [MuslimSalat](https://muslimsalat.com) API. The app saves the current month (and the next one near month end) and schedules local notifications from it, so alerts never need the network. They are topped up at launch and by a background refresh, within iOS's limit of 64 pending notifications.

A few rules worth knowing before you change anything:

- **Local mosque first.** Don't send a `method` or `asr` value unless the user picked one, and never store `prayer_method_id` to send it back. Without them, the API uses the local mosque's own timetable, and the app shows its name ("Times: Regent's Park Mosque"). Times are fetched again after a move of about 5 km or to another city.
- **Times are local to the place**, not the phone's time zone.
- **The API key** in `App/Config.swift` identifies this app. It isn't a secret. If you publish your own build, please ask for your own key at info@muslimsalat.com.
- **API quirks** (handled in `MuslimSalatKit/Sources/MuslimSalatKit/APIModels.swift` and `Dates.swift`): dates come unpadded (`2026-12-6`), times look like `6:05 am`, numbers sometimes arrive as strings, and an unknown place comes back with `status_valid: 0`.
- **Notification sounds** are capped at 30 seconds by iOS, so alerts use short `.caf` clips from `App/Resources/Audio/` and the full adhan plays in the app. Alert identifiers (`ms.<day>.<prayer>`) match the Apple Watch app's, so an alert shows only once.
- **Widgets** read the saved place through the App Group. Keep bundled fonts out of widget views: the widget process can lose them and then draws the whole widget black. If previews stay black in the simulator, delete the app and run it again.

Code behind `#if GLASSES` belongs to a separate Meta glasses build and isn't compiled into this project.

## Contributing

Contributions are welcome: bug reports, fixes and new features.

1. Open an issue first for anything bigger than a small fix, so we can agree on the approach.
2. Keep pull requests focused on one change.
3. Run `swift test --package-path MuslimSalatKit` before you push, and check the change on an iPhone and an iPad simulator, in light and dark mode.

Please keep Dynamic Type, VoiceOver and Reduce Motion working.

## Design

The original design boards are in [`docs/design`](docs/design). To regenerate them, run `python3 -B design/build.py` and then `python3 -B design/export.py` (needs Google Chrome).

<details>
<summary>Show the design boards</summary>

| | |
|:-:|:-:|
| Overview<br><img src="docs/design/Main.png" width="380"> | First run<br><img src="docs/design/FirstRun.png" width="380"> |
| Today<br><img src="docs/design/Today.png" width="380"> | Ramadan<br><img src="docs/design/Ramadan.png" width="380"> |
| Adhan and alerts<br><img src="docs/design/Adhan.png" width="380"> | Qibla<br><img src="docs/design/Qibla.png" width="380"> |
| Settings<br><img src="docs/design/Settings.png" width="380"> | Location search<br><img src="docs/design/Location.png" width="380"> |
| Errors and offline<br><img src="docs/design/States.png" width="380"> | Widgets, Lock Screen, Dynamic Island<br><img src="docs/design/Surfaces.png" width="380"> |
| iPad<br><img src="docs/design/iPad.png" width="380"> | Updates<br><img src="docs/design/Updates.png" width="380"> |
| Support<br><img src="docs/design/Support.png" width="380"> | Widgets in Ramadan<br><img src="docs/widgets/widgets-ramadan.png" width="380"> |
| Support tips in the app<br><img src="store/iap-review/tips-screen.png" width="380"> | |

</details>

## MuslimSalat apps

[Android](https://github.com/MuslimSalat/muslimsalat-android) · **iPhone and iPad** · [Apple Watch](https://github.com/MuslimSalat/muslimsalat-apple-watch) · [Wear OS](https://github.com/MuslimSalat/muslimsalat-wear-os) · [Mac](https://github.com/MuslimSalat/muslimsalat-macos) · [Windows](https://github.com/MuslimSalat/muslimsalat-windows) · [ChromeOS](https://github.com/MuslimSalat/muslimsalat-chromeos) · [Vision Pro](https://github.com/MuslimSalat/muslimsalat-vision-pro) · [Meta Quest](https://github.com/MuslimSalat/muslimsalat-quest) · [Meta glasses](https://github.com/MuslimSalat/muslimsalat-meta-glasses) · [WordPress](https://github.com/MuslimSalat/muslimsalat-wordpress)

## License

The code is licensed under [Apache 2.0](LICENSE). The fonts (Amiri Quran, Fraunces) are under the SIL Open Font License, see [`AmiriQuran-OFL.txt`](Shared/Fonts/AmiriQuran-OFL.txt) and [`Fraunces-OFL.txt`](Shared/Fonts/Fraunces-OFL.txt). The adhan recordings aren't covered by the Apache license.

The MuslimSalat name and logo aren't covered by the license either. Please use a different name for your own builds.
