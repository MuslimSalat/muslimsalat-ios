from lib import *

D, L = DARK, LIGHT
DOTS = [0, .15, .515, .66, .86, 1]  # fajr, sunrise, dhuhr, asr, maghrib, isha


def london(state, friday=False, tomorrow=False):
    names = [("Fajr", "", "6:05 am", "adhan"), ("Sunrise", "", "7:47 am", "off"), ("Dhuhr", "", "11:57 am", "adhan"),
             ("Asr", "", "1:37 pm", "adhan"), ("Maghrib", "", "3:55 pm", "adhan"), ("Isha", "", "5:33 pm", "adhan")]
    if friday:
        names = [("Fajr", "", "6:11 am", "adhan"), ("Sunrise", "", "7:53 am", "off"), ("Jumu'ah", "Friday", "11:59 am", "adhan"),
                 ("Asr", "", "1:37 pm", "chime"), ("Maghrib", "", "3:54 pm", "adhan"), ("Isha", "", "5:31 pm", "adhan")]
    if tomorrow:
        names = [("Fajr", "", "6:06 am", "adhan"), ("Sunrise", "", "7:49 am", "off"), ("Dhuhr", "", "11:57 am", "adhan"),
                 ("Asr", "", "1:37 pm", "adhan"), ("Maghrib", "", "3:55 pm", "adhan"), ("Isha", "", "5:32 pm", "adhan")]
    return [n + (s,) for n, s in zip(names, state)]


def today(t, date, h, items, foot="Regent's Park Mosque · Asr standard", place="London"):
    body = (placebar(t, place, date) + h + rows(t, items) +
            f'<div style="font-size:12px;color:{t["muted"]};text-align:center">{foot}</div>')
    return screen(body, t, "today")


def first_run():
    t = D
    def steps(n):
        return '<div style="display:flex;gap:6px;justify-content:center" aria-label="Step %d of 3">' % n + "".join(
            f'<span style="width:{26 if i == n else 8}px;height:8px;border-radius:99px;background:{t["gold"] if i == n else t["line"]}"></span>' for i in (1, 2, 3)) + "</div>"
    welcome = screen(
        steps(1) +
        f'<div style="flex:1;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:18px;text-align:center">'
        f'<img src="{IMG["icon"]}" alt="" style="width:168px;height:168px;border-radius:38px;box-shadow:0 18px 40px rgba(0,0,0,.4)">'
        f'<div style="font:400 30px {AR};color:{t["goldt"]}" dir="rtl" lang="ar">السلام عليكم</div>'
        f'<h3 style="margin:0;font:600 34px/1.15 {SERIF}">Prayer on time,<br>wherever you are</h3>'
        f'<p style="margin:0;max-width:30ch;color:{t["muted"]};font-size:16px">The adhan, today\'s times, the Qibla, and Ramadan when it comes. No account, no ads.</p></div>'
        + btn(t, "Get started") + '<div style="height:26px"></div>', t, gap=14)

    def loc_body(denied):
        top = steps(2) + f'<h3 style="margin:14px 0 0;font:600 30px/1.2 {SERIF}">Where do you pray?</h3>'
        field = (f'<label style="display:flex;flex-direction:column;gap:6px;font-size:13px;color:{t["muted"]}">City or town'
                 f'<span style="display:flex;align-items:center;gap:8px;height:50px;padding:0 16px;border-radius:999px;border:1px solid {t["line"]};background:{t["card"]}">{ic("search", 20, t["muted"])}'
                 f'<input placeholder="Search a city" style="flex:1;min-width:0;border:0;background:transparent;color:{t["ink"]};font:16px {SANS}"></span></label>')
        if denied:
            return screen(top + f'<p style="margin:0;color:{t["muted"]}">Location is off for MuslimSalat. That is fine: search for your city instead.</p>' + field +
                          group(t, [("London", "UK", "chev"), ("London", "Ontario, Canada", "chev")], "Recent searches") +
                          f'<div style="flex:1"></div>' + btn(t, "Turn on location in iOS Settings", "text") + '<div style="height:22px"></div>', t, gap=14)
        return screen(top + f'<p style="margin:0;color:{t["muted"]}">Your location gives the most exact times and a Qibla that turns with you. It is sent to muslimsalat.com only to work out your times.</p>'
                      f'<div style="flex:1;display:flex;align-items:center;justify-content:center"><div style="width:190px;height:230px;border-radius:95px 95px 16px 16px;border:2px solid {t["goldline"]};background:{t["card"]};display:flex;align-items:center;justify-content:center">{ic("pin", 74, t["gold"], 1.2)}</div></div>'
                      + btn(t, "Use my location", "gold", "pin") + btn(t, "Search for a city", "plain", "search") + '<div style="height:26px"></div>', t, gap=14)

    def choice(label, sub, icon, on):
        b = t["gold"] if on else t["line"]
        return (f'<button style="display:flex;align-items:center;gap:14px;width:100%;text-align:left;padding:12px 16px;border-radius:16px;border:2px solid {b};background:{t["goldsoft"] if on else t["card"]};color:{t["ink"]};font-family:{SANS}">'
                f'{ic(icon, 28, t["goldt"])}<span style="display:flex;flex-direction:column;flex:1"><span style="font-size:17px;font-weight:600">{label}</span><span style="font-size:13px;color:{t["muted"]}">{sub}</span></span>'
                f'{ic("check", 22, t["goldt"], 2.4) if on else ""}</button>')
    alerts = screen(steps(3) + f'<h3 style="margin:14px 0 0;font:600 30px/1.2 {SERIF}">How should we call you?</h3>'
                    f'<p style="margin:0;color:{t["muted"]}">For all five prayers. You can change each one later.</p>'
                    + choice("Adhan", "The call to prayer", "adhan", True) + choice("Chime", "A short ring", "chime", False) + choice("Vibrate", "No sound", "vibrate", False)
                    + note_box(t, "<span>iPhone lets a notification play 30 seconds at most. You hear the opening of the adhan; tap the notification for the whole adhan.</span>")
                    + '<div style="flex:1"></div>' + f'<p style="margin:0;font-size:13px;color:{t["muted"]};text-align:center">iOS will ask to allow notifications.</p>'
                    + btn(t, "Allow notifications") + btn(t, "Not now", "text", h=44) + '<div style="height:10px"></div>', t, gap=12)
    done = screen(f'<h3 style="margin:22px 0 0;font:600 34px/1.2 {SERIF}">You are all set</h3>'
                  f'<p style="margin:0;color:{t["muted"]}">Next: Asr at 1:37 pm in London.</p>'
                  + group(t, [("Location", "London", "chev"), ("Method", "Automatic", "chev", "Regent's Park Mosque (London Central Mosque)"), ("Asr", "Standard", "chev", "Shafi'i, Maliki, Hanbali"), ("Alerts", "Adhan", "chev")], "Tap a line to change it")
                  + note_box(t, "<span>12 days of alerts are scheduled on this iPhone. They work without internet.</span>", "check", "ok")
                  + '<div style="flex:1"></div>' + btn(t, "Open today's times") + '<div style="height:26px"></div>', t, gap=14)
    inner = heading("First-run setup", "Three steps, then a summary. Method and Asr stay automatic unless the person changes them. Location permission is never required.") + row(
        phone(welcome, t, "1 · Welcome"),
        phone(loc_body(False), t, "2 · Location", "“Use my location” brings up the iOS permission sheet (While Using)."),
        phone(loc_body(True), t, "2b · Location refused", "Goes straight to search. The app is never blocked."),
        phone(alerts, t, "3 · Alerts", "The 30-second limit is stated before permission is asked."),
        phone(done, t, "Done", "One summary; each line opens its setting."))
    page("FirstRun.dc.html", "First-run setup", width_for(5), 1360, inner)


def today_board():
    t = D
    a = today(t, "Sun 6 December · 26 Jumada al-Akhirah 1448",
              hero(t, "Asr", "1:37 pm", "0:57:12", .60, DOTS),
              london(["past", "past", "now", "next", "later", "later"]))
    b = today(L, "Sun 6 December · 26 Jumada al-Akhirah 1448",
              hero(L, "Isha", "5:33 pm", "1:12:40", .90, DOTS),
              london(["past", "past", "past", "past", "now", "next"]))
    c = today(t, "Fri 11 December · 2 Rajab 1448",
              hero(t, "Jumu'ah", "11:59 am", "1:11:05", .42, DOTS),
              london(["past", "past", "next", "later", "later", "later"], friday=True))
    d = today(t, "Sun 6 December · 26 Jumada al-Akhirah 1448",
              hero(t, "Fajr", "Tomorrow 6:06 am", "8:51:40", .02, DOTS, label="Next, tomorrow"),
              [r[:4] + ("later",) for r in london(["later"] * 6, tomorrow=True)],
              "Showing Monday · Isha today was 5:33 pm")
    inner = heading("Today", "The first screen. Tap the place to change it; tap a bell or speaker icon to change that prayer's alert.") + row(
        phone(a, t, "Afternoon, dark", "Dhuhr is current (gold), Asr is next, earlier prayers dimmed."),
        phone(b, L, "Evening, light", "Maghrib is current, Isha is next."),
        phone(c, t, "Friday", "Dhuhr reads Jumu'ah. Asr is set to chime here, as its icon shows."),
        phone(d, t, "After Isha", "The list rolls over to tomorrow and Fajr becomes the hero."))
    page("Today.dc.html", "Today screen", width_for(4), 1360, inner)


def ramadan_board():
    t = D
    chip = f'<span style="display:flex;align-items:center;gap:6px;min-height:36px;padding:0 14px;border-radius:999px;background:{t["goldsoft"]};border:1px solid {t["goldline"]};color:{t["goldt"]};font-weight:700;font-size:14px">{ic("moon", 16, t["goldt"])}Ramadan 3</span>'
    date = "Wed 10 February · 3 Ramadan 1448"
    def kl(state, rem="5:38 am"):
        base = [("Suhoor reminder", "", rem, "chime"), ("Imsak", "stop soon", "6:08 am", "chime"), ("Fajr", "suhoor ends", "6:18 am", "adhan"),
                ("Sunrise", "", "7:26 am", "off"), ("Dhuhr", "", "1:29 pm", "adhan"), ("Asr", "", "4:49 pm", "adhan"),
                ("Iftar", "Maghrib", "7:30 pm", "adhan"), ("Isha", "", "8:41 pm", "adhan")]
        return [b + (s,) for b, s in zip(base, state)]
    def strip(text, kind="gold"):
        bg, fg = (t["goldsoft"], t["goldt"]) if kind == "gold" else (t["warnbg"], t["warn"])
        return f'<div style="width:100%;box-sizing:border-box;padding:8px 10px;border-radius:12px;background:{bg};color:{fg};font-size:13px;text-align:center;line-height:1.4">{text}</div>'
    def scr(place, h, items, rh=38, foot=""):
        f = f'<div style="font-size:12px;color:{t["muted"]};text-align:center">{foot}</div>' if foot else ""
        return screen(placebar(t, place, date, chip) + h + rows(t, items, rh, 15) + f, t, "today", gap=9)
    dots = [.04, .13, .52, .72, .90, 1]
    a = scr("Kuala Lumpur", hero(t, "Fajr", "6:18 am", "0:38:00", .0, dots, strip=strip("<b>Imsak 6:08 am</b> · eat and drink until Fajr"), h=132),
            kl(["past", "later", "next", "later", "later", "later", "later", "later"]))
    b = scr("Kuala Lumpur", hero(t, "Fajr", "6:18 am", "0:05:48", .01, dots, strip=strip("<b>Imsak: stop eating soon</b><br>Fajr ends suhoor at 6:18 am", "warn"), h=132),
            kl(["past", "past", "next", "later", "later", "later", "later", "later"]))
    c = scr("Kuala Lumpur", hero(t, "Iftar", "Maghrib · 7:30 pm", "2:20:00", .82, dots, strip=strip("One adhan at Maghrib: that is the time to break the fast"), h=132),
            kl(["past", "past", "past", "past", "past", "now", "next", "later"]))
    ldn = [("Suhoor reminder", "", "5:14 am", "chime", "past"), ("Fajr", "suhoor ends", "5:44 am", "adhan", "past"), ("Sunrise", "", "7:21 am", "off", "past"),
           ("Dhuhr", "", "12:20 pm", "adhan", "past"), ("Asr", "", "2:40 pm", "adhan", "now"), ("Iftar", "Maghrib", "5:09 pm", "adhan", "next"), ("Isha", "", "6:40 pm", "adhan", "later")]
    d = scr("London", hero(t, "Iftar", "Maghrib · 5:09 pm", "1:09:00", .80, dots, h=140), ldn, 42,
            "Imsak is the same as Fajr for this method")
    inner = heading("Ramadan mode", "Turns itself on from the Hijri date (with the adjustment setting) and off again after Ramadan. A banner, a day counter, and Suhoor, Imsak and Iftar rows.") + row(
        phone(a, t, "Before dawn", "Suhoor reminder has just chimed. Fajr is the hero; Imsak sits under the countdown."),
        phone(b, t, "Between Imsak and Fajr", "Worded as agreed: stop eating soon; Fajr ends suhoor."),
        phone(c, t, "Afternoon", "Maghrib is relabelled Iftar. One alert, never two."),
        phone(d, t, "Where Imsak equals Fajr", "London: no separate Imsak row or alert (please confirm, see the overview)."))
    page("Ramadan.dc.html", "Ramadan mode", width_for(4), 1360, inner)


def notif(title, body, when="now", ts=True, actions=None):
    lab = '<span style="font-weight:700;letter-spacing:.04em">TIME SENSITIVE</span>' if ts else "<span>MuslimSalat</span>"
    card = (f'<div style="display:flex;gap:11px;padding:12px 14px;border-radius:22px;background:rgba(244,243,248,.94);color:#14141A">'
            f'<img src="{IMG["icon"]}" alt="" style="width:38px;height:38px;border-radius:9px;flex:none">'
            f'<div style="flex:1;min-width:0;display:flex;flex-direction:column;gap:1px"><div style="display:flex;justify-content:space-between;font-size:11px;color:#55555F">{lab}<span>{when}</span></div>'
            f'<div style="font-weight:600;font-size:15px">{title}</div><div style="font-size:14px;line-height:1.35">{body}</div></div></div>')
    if actions:
        card += '<div style="display:flex;flex-direction:column;border-radius:18px;overflow:hidden;background:rgba(244,243,248,.94);color:#14141A">' + "".join(
            f'<button style="display:flex;justify-content:space-between;align-items:center;min-height:50px;padding:0 18px;border:0;{"border-top:1px solid #D6D5DE;" if i else ""}background:transparent;color:#14141A;font:{600 if a[0] == "Stop" else 500} 16px {SANS}"><span>{a[0]}</span>{ic(a[1], 20)}</button>'
            for i, a in enumerate(actions)) + "</div>"
    return card


def lock(t, clock, date, cards, justify="flex-end"):
    return (f'<div style="flex:1;display:flex;flex-direction:column;padding:64px 12px 34px;gap:10px;background:radial-gradient(circle at 50% 20%,#2B3670 0%,#0A0F22 75%);color:#fff;box-sizing:border-box">'
            f'<div style="text-align:center;font:500 17px {SANS}">{date}</div><div style="text-align:center;font:600 82px/1 {SANS};font-variant-numeric:tabular-nums">{clock}</div>'
            f'<div style="flex:1;display:flex;flex-direction:column;justify-content:{justify};gap:8px">{cards}</div></div>')


def adhan_screen(t, ar, name, time, pos, frac, foot):
    return (f'<div style="flex:1;display:flex;flex-direction:column;align-items:center;padding:70px 24px 34px;gap:14px;text-align:center;box-sizing:border-box;background:radial-gradient(circle at 50% 34%,#2A3570 0%,#10172E 68%)">'
            f'<div style="font:600 13px {SANS};letter-spacing:.1em;text-transform:uppercase;color:{t["goldt"]}">Adhan</div>'
            f'<div style="width:236px;height:290px;border-radius:118px 118px 16px 16px;border:2px solid {t["goldline"]};display:flex;flex-direction:column;align-items:center;justify-content:center;gap:6px;margin-top:6px">'
            f'<div dir="rtl" lang="ar" style="font:700 40px/1.5 {AR};color:{t["goldt"]}">{ar}</div></div>'
            f'<div style="font:600 46px/1.1 {SERIF};margin-top:8px">{name}</div><div style="color:{t["muted"]};font-size:17px">{time}</div>'
            f'<div style="width:100%;display:flex;flex-direction:column;gap:6px;margin-top:14px"><div style="height:5px;border-radius:9px;background:{t["line"]}"><div style="width:{frac}%;height:5px;border-radius:9px;background:{t["gold"]}"></div></div>'
            f'<div style="display:flex;justify-content:space-between;font-size:12px;color:{t["muted"]};font-variant-numeric:tabular-nums"><span>{pos}</span><span>3:24</span></div></div>'
            f'<div style="flex:1"></div>' + btn(t, "Stop", "gold", "stop", 64) +
            f'<div style="font-size:13px;color:{t["muted"]}">{foot}</div></div>')


def adhan_board():
    t = D
    a = lock(t, "3:55", "Sunday 6 December", notif("Maghrib · 3:55 pm", "London. Tap to hear the full adhan."))
    b = lock(t, "3:55", "Sunday 6 December", notif("Maghrib · 3:55 pm", "London. Tap to hear the full adhan.", actions=[("Play full adhan", "play"), ("Stop", "stop")]))
    c = adhan_screen(t, "الله أكبر", "Maghrib", "3:55 pm · London", "0:41", 20, "Tap anywhere to stop")
    d = lock(t, "5:38", "Wednesday 10 February",
             notif("Suhoor reminder", "Imsak in 30 minutes (6:08 am). Fajr 6:18 am.", ts=True) +
             notif("Imsak: stop eating soon", "Fajr ends suhoor at 6:18 am.", "later", True) +
             notif("Iftar: Maghrib · 7:30 pm", "Kuala Lumpur. Tap to hear the full adhan.", "later") +
             notif("Asr in 15 minutes", "4:49 pm · Kuala Lumpur", "later", False) +
             notif("Sunrise · 7:26 am", "The time for Fajr has ended. (Silent)", "later", False))
    inner = heading("Adhan and notifications", "At prayer time with the app closed, the notification plays the first 18 seconds of the adhan. Tapping it opens the full-screen adhan. With the app open, the full-screen adhan starts by itself.") + row(
        phone(a, t, "Notification at prayer time", "Time Sensitive, so a Focus can let it through. The silent switch is respected."),
        phone(b, t, "Long press", "Stop is always there. Dismissing the notification also stops the sound."),
        phone(c, t, "Adhan playing", "Also plays if the app is opened within five minutes of the prayer. Any tap stops it."),
        phone(d, t, "Other notifications (samples)", "Suhoor and Imsak: chime only. Pre-prayer reminder and sunrise: gentle or silent. None of these ever plays the adhan."))
    page("Adhan.dc.html", "Adhan and notifications", width_for(4), 1360, inner)
