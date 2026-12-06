from lib import *
from screens1 import london, today, DOTS

D, L = DARK, LIGHT


def qibla_screen(t, d, status, sub, extra="", on=False, place="Qibla from your location"):
    st = t["goldt"] if on else t["ink"]
    body = (f'<div style="display:flex;flex-direction:column;align-items:center;gap:2px;text-align:center"><h3 style="margin:0;font:600 30px {SERIF}">Qibla</h3><div style="font-size:13px;color:{t["muted"]}">{place}</div></div>'
            f'<div style="flex:1;min-height:0;display:flex;align-items:center;justify-content:center">{d}</div>'
            f'<div style="text-align:center;font:600 28px/1.25 {SERIF};color:{st};font-variant-numeric:tabular-nums">{status}</div>'
            f'<div style="text-align:center;font-size:14px;color:{t["muted"]}">{sub}</div>{extra}<div style="height:6px"></div>')
    return screen(body, t, "qibla")


def qibla_board():
    t = dict(D, bg="radial-gradient(circle at 50% 45%,#25306A 0%,#0A0F22 75%)")
    a = qibla_screen(t, dial(330, 85, t=t), "Turn right 34°", "119° from north · 4,794 km to Makkah")
    b = qibla_screen(t, dial(330, 119, halo=True, t=t), "You are facing the Qibla", "119° from north · 4,794 km to Makkah", on=True)
    fig8 = '<svg width="120" height="56" viewBox="0 0 120 56" fill="none" stroke="#FFDB8A" stroke-width="2.5" stroke-linecap="round" aria-hidden="true"><path d="M60 28C45 4 12 4 12 28s33 24 48 0 48-24 48 0-33 24-48 0z"/></svg>'
    c = qibla_screen(t, dial(262, 64, t=t), "Turn right 55°", "The compass is not sure yet",
                     f'<div style="display:flex;flex-direction:column;align-items:center;gap:6px;padding:12px;border-radius:16px;background:{t["warnbg"]};color:{t["warn"]};font-size:13px;text-align:center">{fig8}<span>Move your iPhone in a figure of eight, away from metal and magnetic cases. Hold it flat.</span></div>')
    d = qibla_screen(t, dial(320, 0, mark=False, t=t), "119° from north", "4,794 km to Makkah",
                     note_box(t, "<span>No true-north compass here (location off, or no sensor). The dial is north up: line its top with north, then follow the needle.</span>"),
                     place="Qibla from London")
    inner = heading("Qibla", "The website's astrolabe: a layered dial that turns with the phone, true north from CoreLocation, a needle and Kaaba mark on the bearing.") + row(
        phone(a, t, "Guiding", "The dial follows the heading; guidance says which way to turn."),
        phone(b, t, "Facing (within 3°)", "Gold glow and one haptic tap."),
        phone(c, t, "Needs calibration", "Shown when heading accuracy is poor or the phone is tilted."),
        phone(d, t, "No compass", "Never a dead end: bearing and distance from the chosen place."))
    page("Qibla.dc.html", "Qibla screen", width_for(4), 1360, inner)


def settings_board():
    t = D
    root = screen(nav(t, "Settings", "") +
                  group(t, [("Location", "London", "chev", "Automatic", "pin"), ("Calculation method", "Automatic", "chev", "Times: " + RP), ("Asr", "", "none", "Automatic: as my local mosque")]) +
                  segmented(t, ["Automatic", "Standard", "Hanafi"], "Automatic") +
                  group(t, [("Alerts", "Adhan", "chev", "", "adhan"), ("Ramadan", "Suhoor 30 min", "chev", "", "moon")]) +
                  group(t, [("Display", "System", "chev", "12-hour · theme"), ("General", "", "chev", "Language, Live Activity, about, privacy")],
                        foot="Alerts are scheduled through Thu 17 December.") , t, "settings", gap=12)
    seg_modes = lambda m: ic(m, 20, t["goldt"])
    def prayer(n, mode, m):
        return (n, mode, "chev", "", m)
    alerts = screen(nav(t, "Alerts") +
                    f'<div style="font-size:12px;color:{t["muted"]};padding:0 14px -4px">SET ALL FIVE PRAYERS</div>' +
                    segmented(t, ["Adhan", "Chime", "Vibrate", "Silent", "Off"], "Adhan") +
                    group(t, [prayer("Fajr", "Adhan", "adhan"), prayer("Sunrise", "Off", "off"), prayer("Dhuhr", "Adhan", "adhan"), prayer("Asr", "Adhan", "adhan"), prayer("Maghrib", "Adhan", "adhan"), prayer("Isha", "Adhan", "adhan")], mh=44) +
                    group(t, [("Remind me before", "Off", "chev"), ("Adhan volume in the app", "80%", "chev"), ("Play in app on silent", "", "offsw")], mh=44) +
                    note_box(t, "<span>Notification sound: ringer volume, 18 s. Full adhan: when you tap it or the app is open. To hear it during a Focus, allow Time Sensitive.</span>"),
                    t, "settings", gap=10)
    one = screen(nav(t, "Fajr", "Alerts") +
                 group(t, [("Adhan", "", "check", "The call to prayer", "adhan"), ("Chime", "", "none", "A short ring", "chime"), ("Vibrate only", "", "none", "Follows your iPhone's haptics setting", "vibrate"),
                           ("Silent notification", "", "none", "Shows on screen, no sound", "silent"), ("Off", "", "none", "Nothing", "off")]) +
                 group(t, [("Fajr recording", "Standard", "chev", "A recording with the extra Fajr line will appear here"), ("Remind me before", "15 min", "chev")]) +
                 btn(t, "Play adhan", "plain", "play") + btn(t, "Send a test notification", "text", h=44), t, "settings", gap=12)
    ram = screen(nav(t, "Ramadan") +
                 f'<div style="font:600 12px {SANS};letter-spacing:.06em;color:{t["muted"]};padding:0 14px">SUHOOR REMINDER, BEFORE IMSAK</div>' +
                 segmented(t, ["Off", "15", "30", "45", "60"], "30") +
                 group(t, [("Imsak alert", "", "on", "Chime. Stop eating soon; Fajr ends suhoor.")], foot="Suhoor and Imsak never play the adhan. Iftar is the Maghrib adhan.") +
                 f'<div style="font:600 12px {SANS};letter-spacing:.06em;color:{t["muted"]};padding:0 14px">HIJRI DATE ADJUSTMENT</div>' +
                 segmented(t, ["-2", "-1", "0", "+1", "+2"], "0") +
                 f'<div style="font-size:12px;color:{t["muted"]};padding:0 14px;line-height:1.45">Today reads 26 Jumada al-Akhirah 1448. Ramadan is expected to begin about 8 February 2027; follow your local moon sighting and adjust here if it differs.</div>' +
                 group(t, [("Ramadan mode", "Automatic", "none", "On during the ninth month")]), t, "settings", gap=11)
    method = screen(nav(t, "Method") +
                    f'<label style="display:flex;align-items:center;gap:8px;height:44px;padding:0 14px;border-radius:999px;border:1px solid {t["line"]};background:{t["card"]}">{ic("search", 18, t["muted"])}<input aria-label="Search methods" placeholder="Search 67 methods" style="flex:1;min-width:0;border:0;background:transparent;color:{t["ink"]};font:16px {SANS}"></label>' +
                    group(t, [("Automatic: my local mosque", "", "check", "Recommended. Now: " + RP)]) +
                    group(t, [("Birmingham Central Mosque", "", "none", "Checked against its timetable"), ("East London Mosque", "", "none", "Checked · London Unified Prayer Timetable"),
                              ("ISNA / Fiqh Council (15°)", "", "none", "Checked against its timetable"), ("Moonsighting Committee Worldwide", "", "none", "Fajr 18°, Isha 18°"),
                              ("Muslim World League", "", "none", "Fajr 18°, Isha 17°"), ("Umm Al-Qura University, Makkah", "", "none", "Fajr 18.5°, Isha 90 min after sunset")], "All methods"), t, "settings", gap=11)
    chosen = screen(nav(t, "Method") +
                    note_box(t, "<span><b>Muslim World League replaces your local mosque's timetable</b> (Regent's Park Mosque).</span>", "warn", "warn") +
                    btn(t, "Back to Automatic: my local mosque", "gold", h=48) +
                    group(t, [("Automatic: my local mosque", "", "none", "Recommended")]) +
                    group(t, [("Birmingham Central Mosque", "", "none", "Checked against its timetable"), ("Muslim World League", "", "check", "Fajr 18°, Isha 17°"),
                              ("Umm Al-Qura University, Makkah", "", "none", "Fajr 18.5°, Isha 90 min after sunset")], "All methods") +
                    times_line(t, "Muslim World League · your choice", "The same line appears on Today"), t, "settings", gap=11)
    gen = screen(nav(t, "Display and general") +
                 segmented(t, ["12-hour", "24-hour"], "12-hour") + segmented(t, ["System", "Light", "Dark"], "System") +
                 group(t, [("Language", "System", "chev", "Opens iOS Settings"), ("Live Activity countdown", "", "on", "Starts when you open the app")]) +
                 group(t, [("About MuslimSalat", "1.0", "chev"), ("How times are calculated", "", "chev", "muslimsalat.com"), ("Privacy policy", "", "chev")], "About") +
                 note_box(t, "<span>No account, no ads, no analytics. Your place is sent to muslimsalat.com only to fetch prayer times.</span>"), t, "settings", gap=12)
    inner = heading("Settings", "Same set and order as every MuslimSalat app: Location, Method, Asr, Alerts, Ramadan, Display, General.") + row(
        phone(root, t, "Settings"), phone(alerts, t, "Alerts"), phone(one, t, "One prayer"), phone(ram, t, "Ramadan"),
        phone(method, t, "Calculation method", "Names and details come from /api/methods.json and are cached."), phone(chosen, t, "A method chosen", "Says what it replaces; Automatic is one tap away. Choosing an Asr does the same for the mosque's Asr."), phone(gen, t, "Display and general"))
    page("Settings.dc.html", "Settings screens", width_for(7), 1360, inner)


def field(t, value, busy=False):
    right = f'<span style="width:18px;height:18px;border-radius:50%;border:2px solid {t["line"]};border-top-color:{t["gold"]}" aria-label="Searching"></span>' if busy else ""
    return (f'<label style="display:flex;align-items:center;gap:8px;height:50px;padding:0 16px;border-radius:999px;border:1px solid {t["gold"] if value else t["line"]};background:{t["card"]}">{ic("search", 20, t["muted"])}'
            f'<input aria-label="Search a city" value="{value}" placeholder="Search a city" style="flex:1;min-width:0;border:0;background:transparent;color:{t["ink"]};font:16px {SANS}">{right}</label>')


def location_board():
    t = L
    saved = group(t, [("London", "", "check", "UK · in use"), ("Makkah", "", "chev", "Saudi Arabia"), ("Kuala Lumpur", "", "chev", "Malaysia")], "Saved places", "Swipe a place to remove it.")
    a = screen(nav(t, "Location") + field(t, "") + group(t, [("Automatic", "", "none", "Use this iPhone's location", "pin"), ("Update while travelling", "", "offsw", "Needs “Always” location")], foot="Moving about 5 km or to another city brings that place's mosque times.") + saved, t, "settings", gap=14)
    kbd = f'<div style="flex:1"></div><div style="height:250px;margin:0 -16px;background:{t["card2"]};display:flex;align-items:center;justify-content:center;color:{t["muted"]};font-size:13px">iOS keyboard</div>'
    b = screen(nav(t, "Location") + field(t, "new york", True) + f'<div style="font-size:13px;color:{t["muted"]};text-align:center">Searching muslimsalat.com…</div>' + kbd, t, None, gap=14)
    result = (f'<div style="background:{t["card"]};border:2px solid {t["gold"]};border-radius:16px;padding:18px;display:flex;flex-direction:column;gap:10px">'
              f'<div style="font:600 12px {SANS};letter-spacing:.07em;text-transform:uppercase;color:{t["goldt"]}">Is this your place?</div>'
              f'<div style="font:600 30px/1.15 {SERIF}">New York</div><div style="color:{t["muted"]}">New York, NY, USA</div>'
              f'<div style="font-size:14px">Local time zone: America/New_York<br>Qibla 58° from north<br>Times: Muslim Center of New York (local mosque)</div>'
              + btn(t, "Use this place") + btn(t, "Not it, search again", "text", h=44) + "</div>")
    c = screen(nav(t, "Location") + field(t, "new york") + result + note_box(t, "<span>Add a country if the wrong one appears, for example “London Ontario”.</span>"), t, "settings", gap=14)
    d = screen(nav(t, "Location") + field(t, "lundon bridgee") +
               f'<div style="display:flex;flex-direction:column;align-items:center;gap:10px;text-align:center;padding:34px 10px">{ic("search", 44, t["dim"], 1.4)}<div style="font:600 24px {SERIF}">Place not found</div><div style="color:{t["muted"]}">Check the spelling, or try the nearest town with its country.</div></div>' +
               saved, t, "settings", gap=14)
    inner = heading("Location search", "Text search through the MuslimSalat API; the answer's city, state and country are shown for confirmation before anything changes. Shown in the light theme.") + row(
        phone(a, t, "Location", "With “While Using”, a move is noticed when the app is opened. The switch (off by default) lets iOS wake the app after a move so alerts follow you."),
        phone(b, t, "Searching"),
        phone(c, t, "Confirm the result", "Repeated names (state equal to city) are shown once."),
        phone(d, t, "Not found", "The API's “place not found” answer."))
    page("Location.dc.html", "Location search", width_for(4), 1360, inner)


def banner(t, icon, text, action="", kind="warn"):
    a = f'<button style="align-self:flex-start;min-height:36px;padding:0 14px;border-radius:999px;border:1px solid currentColor;background:none;color:inherit;font:600 13px {SANS}">{action}</button>' if action else ""
    return note_box(t, f"<span>{text}</span>", icon, kind, a)


def states_board():
    t = D
    date = "Sun 6 December · 26 Jumada al-Akhirah 1448"
    lst = london(["past", "past", "now", "next", "later", "later"])
    def home(b, items=lst, d=date, place="London", count="0:57:12", rh=36, h=None, who=RP):
        h = h or hero(t, "Asr", "1:37 pm", count, .60, DOTS, h=132)
        return screen(placebar(t, place, d) + b + h + rows(t, items, rh, 15) + times_line(t, who), t, "today", gap=9)
    a = home(banner(t, "wifioff", "Offline. Showing times saved on 1 December. Your alerts still work.", kind="gold"))
    center = lambda icon, title, text, buttons: (f'<div style="flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:14px;text-align:center;padding:0 12px">{ic(icon, 56, t["goldt"], 1.3)}'
                                                 f'<div style="font:600 28px/1.2 {SERIF}">{title}</div><div style="color:{t["muted"]}">{text}</div></div>{buttons}')
    b = screen(placebar(t, "London", date) + center("wifioff", "Connect once to get started", "MuslimSalat needs the internet the first time, to save this month's times. After that it works offline.", btn(t, "Try again")), t, "today")
    sk = lambda w, h: f'<div style="width:{w};height:{h}px;border-radius:12px;background:{t["card2"]}"></div>'
    c = screen(placebar(t, "London", date) + f'<div aria-label="Loading times" style="display:flex;flex-direction:column;gap:10px;align-items:center;background:{t["card"]};border-radius:16px;padding:22px">{sk("60%", 22)}{sk("40%", 28)}{sk("70%", 54)}</div>' +
               "".join(sk("100%", 44) for _ in range(6)), t, "today")
    d = home(banner(t, "off", "Notifications are off, so there will be no adhan.", "Open iOS Settings"))
    e = home(banner(t, "warn", "Alerts are saved only until Tuesday. Connect to the internet to get next month.", "Update now") +
             f'<div style="padding:12px 14px;border-radius:18px;background:rgba(244,243,248,.96);color:#14141A;display:flex;gap:10px"><img src="{IMG["icon"]}" alt="" style="width:34px;height:34px;border-radius:8px"><div style="font-size:13px;line-height:1.35"><b>Keep your adhan coming</b><br>Open MuslimSalat to schedule the next days.</div></div>',
             rh=31, h=hero(t, "Asr", "1:37 pm", "0:57:12", .60, DOTS, h=106))
    mk = [("Fajr", "", "5:30 am", "adhan", "past"), ("Sunrise", "", "6:50 am", "off", "past"), ("Dhuhr", "", "12:12 pm", "adhan", "past"),
          ("Asr", "", "3:16 pm", "adhan", "now"), ("Maghrib", "", "5:35 pm", "adhan", "next"), ("Isha", "", "7:05 pm", "adhan", "later")]
    f = home(banner(t, "clock", "Makkah time (3 hours ahead of this iPhone). Alerts arrive at the Makkah prayer times.", "Use my location", "gold"),
             mk, "Sun 6 December in Makkah", "Makkah", h=hero(t, "Maghrib", "5:35 pm in Makkah", "1:02:10", .84, DOTS, h=132), who=UQ)
    inner = heading("Errors and offline", "Saved times first, the network second. A problem is a short banner with one way out, never a blank screen.") + row(
        phone(a, t, "Offline, with saved times"), phone(b, t, "First launch, offline"), phone(c, t, "Loading"),
        phone(d, t, "Notifications refused"), phone(e, t, "Saved times running out", "The last of the scheduled slots is this reminder notification (shown inset)."),
        phone(f, t, "A city in another time zone", "Sample Makkah times. Countdown and alerts use the place's own zone."))
    page("States.dc.html", "Errors and offline", width_for(6), 1360, inner)


def update_banner(t, icon, title, text, primary, secondary="", kind="gold"):
    bg, fg = (t["warnbg"], t["warn"]) if kind == "warn" else (t["goldsoft"], t["ink"])
    solid = f"background:{t['gold']};color:{t['onGold']};border:1px solid {t['gold']};"
    quiet = "background:none;color:inherit;border:1px solid transparent;"
    b = f'<button style="min-height:36px;padding:0 16px;border-radius:999px;font:600 13px {SANS};{solid}">{primary}</button>'
    if secondary:
        b += f'<button style="min-height:36px;padding:0 12px;border-radius:999px;font:600 13px {SANS};{quiet}">{secondary}</button>'
    return (f'<div style="display:flex;gap:10px;padding:12px 14px;border-radius:14px;background:{bg};color:{fg};font-size:13px;line-height:1.4">{ic(icon, 20, fg)}'
            f'<div style="display:flex;flex-direction:column;gap:6px;flex:1;min-width:0"><b style="font-size:14px">{title}</b><span>{text}</span><div style="display:flex;gap:8px;flex-wrap:wrap">{b}</div></div></div>')


def updates_board():
    t = D
    date = "Sun 6 December · 26 Jumada al-Akhirah 1448"
    lst = london(["past", "past", "now", "next", "later", "later"])
    def home(b):
        return screen(placebar(t, "London", date) + b + hero(t, "Asr", "1:37 pm", "0:57:12", .60, DOTS, h=132) + rows(t, lst, 35, 15) + times_line(t, RP), t, "today", gap=9)
    a = home(update_banner(t, "download", "Update available", "Version 1.1.0. Sample message from the server.", "Open App Store", "Not now"))
    b = home(update_banner(t, "warn", "Please update", "This version has a fault that matters. Your times and alerts keep working.", "Open App Store", kind="warn"))
    c = home(update_banner(t, "info", "Notice", "Sample notice sent by muslimsalat.com to every app.", "Read more", "Dismiss"))
    d = about_screen(t, group(t, [("Update available", "1.1.0", "chev", "Opens the App Store", "download")]))
    inner = heading("Updates", "The app asks muslimsalat.com at launch and once a day. New times or methods are fetched and every alert rescheduled silently, with no app update and nothing to tap. One banner at a time, and never a push notification. If the check fails, nothing is shown.") + row(
        phone(a, t, "New version", "Shown once per version. “Not now” dismisses it; it stays listed under About."),
        phone(b, t, "Please update (below the minimum)", "Returns on every launch until updated. Never blocks prayer times or alerts."),
        phone(c, t, "Notice", "Shown once for each notice. “Read more” appears only when it has a link."),
        phone(d, t, "About", "iOS apps cannot update themselves: the buttons open the App Store page."))
    page("Updates.dc.html", "Update states", width_for(4), 1360, inner)


def about_screen(t, extra_group="", version="1.0.0"):
    return screen(nav(t, "About", "Display and general") +
                  f'<div style="display:flex;flex-direction:column;align-items:center;gap:8px;padding:6px 0"><img src="{IMG["icon"]}" alt="" style="width:92px;height:92px;border-radius:21px"><div style="font:600 24px {SERIF}">MuslimSalat</div><div style="font-size:13px;color:{t["muted"]}">Version {version}</div></div>' +
                  extra_group +
                  group(t, [("Support MuslimSalat", "", "chev", "Optional. Every feature is free.", "heart")]) +
                  group(t, [("Times and methods", "Checked today", "none", "Refreshed by themselves when they change on the server"), ("How times are calculated", "", "chev", "muslimsalat.com"), ("Credits", "", "chev"), ("Privacy policy", "", "chev")]),
                  t, "settings", gap=12)


def support_screen(t, state=""):
    def tip(price, on=True):
        if not on:
            return f'<button disabled style="min-height:60px;border-radius:16px;border:1px dashed {t["line"]};background:transparent;color:{t["dim"]};font:600 20px {SANS}">{price}</button>'
        return f'<button style="min-height:60px;border-radius:16px;border:1px solid {t["goldline"]};background:{t["goldsoft"]};color:{t["goldt"]};font:700 20px {SANS}">{price}</button>'
    last = state != "partial"
    grid = f'<div style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px;width:100%">{tip("$2.99")}{tip("$9.99")}{tip("$24.99")}{tip("$49.99", last)}</div>'
    msg = ""
    if state == "thanks":
        msg = note_box(t, "<span><b>Thank you for your support.</b></span>", "check", "ok")
    if state == "partial":
        msg = note_box(t, "<span>Waiting for approval of your purchase. There is nothing more to do.</span>", "clock", "gold")
    if msg:
        msg = f'<div style="width:100%;text-align:left">{msg}</div>'
    back = f'<button style="align-self:flex-start;display:flex;align-items:center;gap:2px;background:none;border:0;padding:0;min-height:44px;color:{t["goldt"]};font:500 16px {SANS}">{ic("back", 20)}<span>About</span></button>'
    heart = f'<svg width="76" height="76" viewBox="0 0 24 24" fill="{t["gold"]}" aria-hidden="true" style="flex:none"><path d="{HEART}"/></svg>'
    return screen(back + f'<div style="display:flex;flex-direction:column;align-items:center;gap:16px;text-align:center;padding:8px 6px">{heart}'
                  f'<h3 style="margin:0;font:600 28px/1.2 {SERIF}">Support MuslimSalat</h3>'
                  f'<p style="margin:0;font-size:16px">MuslimSalat is free, with no ads, and we hope to keep it that way.</p>'
                  f'<p style="margin:0;font-size:15px;color:{t["muted"]}">If it helps you pray on time, you can optionally support its upkeep and improvement.</p>'
                  f'{msg}{grid}'
                  f'<p style="margin:0;font-size:13px;color:{t["muted"]}">Your support is entirely optional. Every feature stays free whether or not you contribute.</p></div>',
                  t, "settings", gap=6)


def support_board():
    t = D
    inner = heading("Support", "Only in Settings, About. Four optional tips through the App Store (in-app purchase). They unlock nothing, and nothing else in the app asks for money. Prices shown are US; the App Store gives each country its own.") + row(
        phone(about_screen(t), t, "About", "The Support row is hidden if the App Store returns no product."),
        phone(support_screen(t), t, "Support"),
        phone(support_screen(t, "thanks"), t, "After a tip", "A short thank-you. A failed purchase says it did not go through; a cancelled one says nothing."),
        phone(support_screen(t, "partial"), t, "Pending, and a missing product", "Ask to Buy waits for approval. A product that did not load shows its price greyed out."))
    page("Support.dc.html", "Support screens", width_for(4), 1360, inner)
