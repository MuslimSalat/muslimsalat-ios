from lib import *

BOARDS = [  # file, title, w, h
    ("Main.dc.html", "Overview and feature list", 1856, 1700),
    ("FirstRun.dc.html", "First-run setup", width_for(5), 1360),
    ("Today.dc.html", "Today", width_for(4), 1360),
    ("Ramadan.dc.html", "Ramadan mode", width_for(4), 1360),
    ("Adhan.dc.html", "Adhan and notifications", width_for(4), 1360),
    ("Qibla.dc.html", "Qibla", width_for(4), 1360),
    ("Settings.dc.html", "Settings", width_for(7), 1360),
    ("Location.dc.html", "Location search", width_for(4), 1360),
    ("States.dc.html", "Errors and offline", width_for(6), 1360),
    ("Surfaces.dc.html", "Widgets, Lock Screen, Dynamic Island", 1856, 1300),
    ("iPad.dc.html", "iPad", 2212, 1640),
    ("Updates.dc.html", "Updates", width_for(4), 1360),
    ("Support.dc.html", "Support", width_for(4), 1360),
]


def canvas(upto):
    boards, order, y = {}, [], 0
    for f, title, w, h in BOARDS[:upto]:
        boards[f] = {"x": 0, "y": y, "w": w, "h": h, "title": title}
        order.append(f)
        y += h + 120
    j = {"v": 3, "createdOnFiles": {"v": 1, "at": "2026-12-06T01:20:00Z"}, "title": "MuslimSalat iOS design",
         "launch": {"view": "canvas"}, "pages": [], "boards": boards, "order": order, "notes": {}, "designSystems": []}
    with open(os.path.join(ROOT, "project", "canvas.json"), "w") as fh:
        json.dump(j, fh, indent=1)


def card(title, items, num=False):
    tag = "ol" if num else "ul"
    lis = "".join(f'<li style="margin:0 0 7px">{i}</li>' for i in items)
    return f'<div style="background:#fff;border:1px solid #E7E2D6;border-radius:16px;padding:20px 24px"><h3 style="margin:0 0 12px;font:600 21px {SERIF}">{title}</h3><{tag} style="margin:0;padding-left:20px;font:15px/1.5 {SANS}">{lis}</{tag}></div>'


def main():
    head = f'''<div style="display:flex;gap:28px;align-items:center">
<img src="{IMG['icon']}" alt="MuslimSalat app icon" style="width:128px;height:128px;border-radius:29px">
<div style="display:flex;flex-direction:column;gap:8px"><h1 style="margin:0;font:600 48px/1.12 {SERIF}">MuslimSalat for iPhone and iPad</h1>
<p style="margin:0;font:18px/1.5 {SANS};color:#4B473F;max-width:1200px">Design for approval, 6 December 2026. A quiet companion: it calls the prayer on time, shows today's times and a countdown, points to the Qibla and turns Ramadan mode on by itself. iOS 17 or later, SwiftUI. Sample times are real API answers for London and Kuala Lumpur.</p></div></div>'''
    c1 = [
        card("Today", ["Next prayer as the hero: name, time, live countdown, the day drawn as an arch", "Current prayer in gold, past prayers dimmed; Friday Dhuhr reads Jumu'ah; after Isha the hero is tomorrow's Fajr", "Gregorian and Hijri date; times always in the chosen place's own time zone"]),
        card("Alerts", ["Each prayer: Adhan, Chime, Vibrate, Silent or Off, plus one switch to set all", "Defaults: adhan for Fajr, Dhuhr, Asr, Maghrib and Isha; Sunrise off (silent notice optional), never an adhan", "Pre-prayer reminder: off, 5, 10, 15, 20 or 30 minutes", "Time Sensitive notifications with Stop and Play full adhan", "Scheduled on the phone from saved times; topped up at every launch and in the background; stays under iOS's limit of 64 waiting notifications"]),
        card("Support (Settings, About)", ["Four optional tips as in-app purchases: $2.99, $9.99, $24.99, $49.99; they unlock nothing", "Hidden if the App Store returns no product; never on the home screen or in notifications", "Yours to do in App Store Connect: Paid Apps agreement, tax, banking and the four products (I prepare ids, names, descriptions, screenshots)", "Purchases are declared in the privacy label and policy"]),
        card("Qibla", ["The website's astrolabe dial, true north from the iPhone compass", "Turn left or right guidance, gold glow and a tap of haptics when facing", "Calibration and hold-flat hints; bearing and distance to Makkah when there is no compass"]),
    ]
    c2 = [
        card("Ramadan (turns itself on and off)", ["Banner and day counter, Suhoor, Imsak and Iftar rows", "Suhoor reminder 30 min before Imsak (off, 15, 30, 45, 60); chime, never an adhan", "Imsak: stop eating soon; Fajr ends suhoor", "Iftar is the Maghrib adhan, relabelled, one alert only", "Hijri date adjustment from -2 to +2 days"]),
        card("Place and calculation", ["Automatic location, city search or saved places; location permission is never required", "<b>Automatic: my local mosque</b> (default): the server picks the place's own mosque timetable, or the country's usual method", "A method chosen from the live list (67 today) replaces it, with a note", "Asr: Automatic as my local mosque (default), Standard or Hanafi", "Fresh times after moving about 5 km or into another city", "Today and Settings show whose times these are"]),
        card("Offline", ["This month saved on the phone, next month fetched near month's end, Ramadan fetched when near", "Prayer alerts never need the network at prayer time", "Refetch on a new place, method, Asr, month or device time zone"]),
        card("Display and general", ["12 or 24 hour; System, Light or Dark", "Follows the system language, reusing the website's translations where they fit; right to left layouts", "Dynamic Type, VoiceOver, Reduce Motion", "About and privacy: no account, no ads, no tracking"]),
        card("Updates", ["Checks muslimsalat.com at launch and daily (background refresh when iOS allows)", "Changed times or methods: refetched and every alert rescheduled, silently", "New version: a dismissible banner, once per version, opening the App Store", "Too old: a Please update banner that never blocks times or alerts", "Server notices shown once; no push messages"]),
    ]
    c3 = [
        card("iPhone and iPad surfaces", ["Home Screen widgets: small, medium, large", "Lock Screen widgets: inline, circular, rectangular", "Live Activity and Dynamic Island countdown to the next prayer", "iPad: two columns, both orientations, Split View", "Shared App Group, so the Apple Watch app can join this project later"]),
        card("What iOS does not allow (the app says so)", ["A notification sound can last 30 seconds at most. At prayer time you hear the opening of the adhan; tap it, or have the app open, for the full adhan", "The silent switch mutes notification sounds. Focus lets them through only if Time Sensitive is allowed", "A Live Activity starts while the app is open (switch in Settings) and iOS ends it after 8 hours. Scheduling the next one ahead on iOS 26 will be tried during the build", "iPad cannot vibrate, so Vibrate is hidden there"]),
        card("Please decide", ["Bundle id <b>com.muslimsalat.app</b> (widgets: com.muslimsalat.app.widgets, group: group.com.muslimsalat.app; tips: com.muslimsalat.app.tip3, .tip10, .tip25, .tip50). OK?", "Notification clip: the first <b>18 seconds</b> of adhan, ending at a natural pause, rather than 30 seconds cut mid-phrase. OK?", "The API gives Imsak equal to Fajr in most countries (10 minutes earlier only in 15, such as Malaysia and Saudi Arabia). Design: show one row and send one alert when they are equal. OK?", "Fajr adhan: can you supply a recording with <i>as-salatu khayrun min an-nawm</i>? Until then Fajr uses the one recording, with a slot ready.", "Add an opt-in <b>Ring even on silent</b> for adhan using iOS 26 alarms, or leave it out of version 1? (Left out in these screens.)", "iPad shows a <b>Coming days</b> table in the spare space. Keep or drop?", "<b>Update while travelling</b>: an optional switch, off by default, asking for Always location so alerts follow you without opening the app. OK?"], num=True),
    ]
    cols = "".join(f'<div style="flex:1;min-width:0;display:flex;flex-direction:column;gap:20px">{"".join(c)}</div>' for c in (c1, c2, c3))
    foot = '<p style="margin:0;font:15px/1.5 -apple-system,Inter,sans-serif;color:#4B473F">Screens below: first run, Today, Ramadan, adhan and notifications, Qibla, Settings, location search, errors and offline, widgets and Dynamic Island, iPad, updates, support.</p>'
    page("Main.dc.html", "MuslimSalat iOS overview", 1856, 1700, head + f'<div style="display:flex;gap:24px;align-items:flex-start">{cols}</div>' + foot)


if __name__ == "__main__":
    main()
    canvas(1)
