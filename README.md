# MuslimSalat for iPhone and iPad

Follows `../SPEC.md`.

## Status (6 December 2026)

Step 1, design: published for approval, no app code yet.
Mockups and feature list: https://claude.ai/artifact/H8AwvP2Rv2XXsJakGDZqjU
Includes the update states of SPEC §7 (update available, please update, notice).

Open decisions (waiting for the owner):

1. Bundle id `com.muslimsalat.app` (+ `.widgets`, App Group `group.com.muslimsalat.app`).
2. Notification clip: ~18 s (adhan.mp3 8.9–26.7 s, ends at a pause) instead of 30 s.
3. Imsak equal to Fajr (most countries): one row, one alert.
4. A Fajr adhan recording with "as-salatu khayrun min an-nawm".
5. Opt-in "Ring even on silent" with iOS 26 AlarmKit: add to v1 or not.
6. iPad "Coming days" table: keep or drop.
7. "Update while travelling" switch (off by default, needs Always location) so a move is picked up without opening the app.

## Design sources

`design/*.py` generate the mockup boards (`python3 design/build.py`, output in `design/root/`, not committed).

## Build notes

- Update check: `/api/apps.json` (SPEC §7) is not deployed yet; build against a local v5 or a fixture.
- The iOS API key is live (confirmed 6 December 2026).
- Local mosque matching (SPEC §2): send no `method` and no `asr` unless the user picked one; never store `prayer_method_id` and resend it; refetch after ~5 km or another city; show "Times: <prayer_method_name>" on home and settings.
- When the design is approved (SPEC §6): add "## Approved design" here with the date, artifact link, approved feature list, every decision with the owner's answer, and one rendered and checked PNG per board in `docs/design/`, shown here. Later re-approvals get new dated entries.
- Donate (SPEC §8): none on the App Store for now. Build the About screen so a Donate row can be switched on by `DONATE_ENABLED` (off by default). Not in the mockups.
