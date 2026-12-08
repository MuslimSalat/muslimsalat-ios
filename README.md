# MuslimSalat for iPhone and iPad

Follows `../SPEC.md`.

## Status

Design approved on 6 December 2026 (below). Building the app.

## Design sources

`design/*.py` generate the mockup boards (`python3 -B design/build.py`, output in `design/root/`, not committed); `python3 -B design/export.py` renders them to `docs/design/`.

## Build notes

- Update check: `/api/apps.json` (SPEC §7) is not deployed yet; build against a local v5 or a fixture.
- The iOS API key is live (confirmed 6 December 2026).
- Local mosque matching (SPEC §2): send no `method` and no `asr` unless the user picked one; never store `prayer_method_id` and resend it; refetch after ~5 km or another city; show "Times: <prayer_method_name>" on home and settings.
- A later re-approval gets a new dated entry under "Approved design"; never overwrite an earlier one.
- Support (SPEC §8): Settings → About → "Support MuslimSalat", four consumable StoreKit 2 tips (`<bundle id>.tip3/.tip10/.tip25/.tip50`; $2.99/$9.99/$24.99/$49.99), exact wording from §8, unlock nothing, behind `SUPPORT_ENABLED`, section hidden if no product loads; handle pending and failed purchases and finish every transaction; declare purchases in the privacy label and policy; sandbox testing only. App Store Connect agreement, tax, banking and product creation are the owner's.

## Approved design

### 6 December 2026

Approved by the owner ("Approve, all proposals"). Design: https://claude.ai/artifact/H8AwvP2Rv2XXsJakGDZqjU

#### Feature list as approved

- **Today:** next prayer as the hero (name, time, live countdown, the day drawn as an arch); current prayer in gold, past ones dimmed; Friday Dhuhr reads Jumu'ah; after Isha the hero is tomorrow's Fajr; Gregorian and Hijri date; times in the place's own time zone; "Times: <mosque>" line.
- **Alerts:** each prayer Adhan, Chime, Vibrate, Silent or Off, plus "set all"; adhan by default for the five prayers; sunrise off (silent notice optional); pre-prayer reminder off/5/10/15/20/30; Time Sensitive with Stop and Play full adhan; scheduled from saved times, topped up at launch and in the background, under iOS's 64 limit.
- **Qibla:** the website's astrolabe dial, true north, turn left/right, gold glow and haptic when facing, calibration and hold-flat hints, bearing and distance when there is no compass.
- **Ramadan:** turns itself on and off; banner and day counter; Suhoor reminder (30 min before Imsak; off/15/30/45/60), never an adhan; Imsak "stop eating soon / Fajr ends suhoor"; Iftar is the Maghrib adhan, one alert; Hijri adjustment -2..+2.
- **Place and calculation:** automatic location, city search, saved places; "Automatic: my local mosque" by default; a chosen method (or Asr) replaces it, with a note; Asr Automatic, Standard or Hanafi; refetch after about 5 km or another city.
- **Offline:** this month saved, next month near month's end; alerts never need the network; refetch on new place, method, Asr, month or time zone.
- **iPhone and iPad surfaces:** Home Screen widgets (small, medium, large); Lock Screen widgets (inline, circular, rectangular); Live Activity and Dynamic Island countdown; iPad two columns with a Coming days table; App Group shared with a later watch app.
- **Updates (SPEC 7):** silent refetch on new data; dismissible "Update available" once per version; "Please update" that never blocks; notices once.
- **Support (SPEC 8):** Settings, About, "Support MuslimSalat": four optional consumable tips ($2.99, $9.99, $24.99, $49.99) that unlock nothing.
- **Display and general:** 12/24 hour; System/Light/Dark; follows the system language, reusing the website's translations where they fit; Dynamic Type, VoiceOver, Reduce Motion; no account, ads or tracking.

#### Decisions

| # | Question | Owner's answer |
|---|---|---|
| 1 | Bundle id | `com.muslimsalat.app` (widgets `.widgets`, App Group `group.com.muslimsalat.app`, tips `.tip3 .tip10 .tip25 .tip50`) |
| 2 | Notification clip length | About 18 s, ending at a natural pause |
| 3 | Imsak equal to Fajr | One row, one alert |
| 4 | Fajr recording with "as-salatu khayrun min an-nawm" | Fajr uses its own recording (supplied 6 Dec 2026, see "Fajr adhan" below); every other prayer keeps the standard adhan |
| 5 | "Ring even on silent" (iOS 26 alarms) | Left out of version 1 |
| 6 | iPad "Coming days" table | Keep |
| 7 | "Update while travelling" (Always location) | Include, off by default |

#### Boards

**Overview and feature list**

![Overview and feature list](docs/design/Main.png)

**First-run setup**

![First-run setup](docs/design/FirstRun.png)

**Today**

![Today](docs/design/Today.png)

**Ramadan mode**

![Ramadan mode](docs/design/Ramadan.png)

**Adhan and notifications**

![Adhan and notifications](docs/design/Adhan.png)

**Qibla**

![Qibla](docs/design/Qibla.png)

**Settings**

![Settings](docs/design/Settings.png)

**Location search**

![Location search](docs/design/Location.png)

**Errors and offline**

![Errors and offline](docs/design/States.png)

**Widgets, Lock Screen, Dynamic Island**

![Widgets, Lock Screen, Dynamic Island](docs/design/Surfaces.png)

**iPad**

![iPad](docs/design/iPad.png)

**Updates**

![Updates](docs/design/Updates.png)

**Support**

![Support](docs/design/Support.png)

## Fajr adhan

Fajr, and only Fajr, plays its own recording with the extra line "as-salatu khayrun min an-nawm".

- `App/Resources/Audio/adhan-fajr.mp3`: the full recording (4 min 2 s, 96 kbps, no tags), played with AVAudioPlayer while the app is open or when a Fajr notification is tapped.
- `App/Resources/Audio/adhan-fajr-notify.caf`: the Fajr notification sound, the first 17.8 s with a one-second fade, mono IMA4 (iOS caps a notification sound at 30 s). Cut from the mp3 with `ffmpeg -t 17.8 -af afade=t=out:st=16.8:d=1.0 -ac 1 -ar 44100` then `afconvert -f caff -d ima4`.
- Code: `AdhanPlayer.recording(fajr:)` and `NotificationScheduler.fajrClip` pick them; if a file is missing the standard adhan is used.
- Provenance (repo only, not in the app or the store text): source abodehq/Athan-MP3, "Athan Al-fajer - Malek chebae.mp3", no licence stated; the owner confirmed on 6 Dec 2026 that we may use it. The Mac session removed the tags.

## Month view, Share and widgets (7 December 2026)

Asked for by the owner through the Android session; the same three changes were made on Android. In code, not yet in a store build (build 3 went to review on 6 December).

- **Month view:** the calendar button in the Today toolbar opens the saved days of a month as a table (Fajr to Isha; in a Ramadan month Imsak is added and Maghrib reads Iftar). Today is gold, past days are dimmed, Fridays are marked, and the arrows go to the next or previous month when it is saved. `App/Views/MonthView.swift`.
- **Share:** a Share button in the Today toolbar and in the month view sends one line of text and a link to the website for the chosen place, so WhatsApp and others build a preview from the site's own image. The link shapes (Today `?d=`, month `&view=calendar#month`, Ramadan `/ramadan?d=`; `method=` and `asr=` only when chosen) are built in `ShareLinks` (MuslimSalatKit), with tests.
- **Widgets:** the gallery preview was already a real sample (`placeholder` and `getSnapshot`). The large widget's rows now stretch to fill the widget, and the circular Lock Screen widget no longer repeats the prayer name. Check them with `MS_GALLERY=1` (debug builds), or `StoreScreenshots.testWidgetGallery`.
- **Tips preview:** debug builds only, `MS_TIPS_PREVIEW=1` shows the Support screen with the four tips, for the in-app purchase review screenshot (`store/iap-review/tips-screen.png`).

## Astrolabe widget (7 December 2026)

- A second widget, "Astrolabe", in small, medium and large, beside "Prayer times". The dial, its numbers and the brass
  pictures are the Vision Pro app's (`apps/vision-pro`, `design/layers.py`), copied into the kit (night plate only).
- Both widgets are dark by default, also when the phone is in light mode. Light only if chosen in Settings › Display.
- On a tinted Home Screen the Astrolabe widget shows the plain layout, because tinting flattens the brass.
- Checked in the widget picker on the iPhone simulator (all six previews). Not yet checked on a device (memory use).
- Widgets and the Live Activity use the system serif, and the Arabic names on the large dial are drawn as shapes. The process that draws widgets can lose a font bundled with the app (the file moves on every install), and then shows the whole widget black. Keep bundled fonts out of widget views.
- If previews stay black in the simulator after changing this, delete the app first: iOS keeps the saved previews while the build number is unchanged.

## Release

`tools/release.sh <build> <work folder> --upload`

Do not export a plain unsigned archive. It drops the App Group and time-sensitive
entitlements: the app still works, but widgets say "Open MuslimSalat to choose a
place" (builds 1 to 4 did this). The script writes them in and refuses to upload
if any is missing from the exported app.

## Meta glasses testers' build (8 December 2026)

`python3 -I ../meta-glasses/ios/testers.py developer` (or `release-channel`) writes `MuslimSalatGlasses.xcodeproj` from this project, adding the module and a Settings > Glasses screen. The store project never references Meta's toolkit; the code here is behind `#if GLASSES`. Details: `../meta-glasses/docs/submission/README.md`. Never submit that build for public release.
