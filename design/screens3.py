from lib import *
from screens1 import london, DOTS

D, L = DARK, LIGHT


def widget(t, w, h, inner, label):
    return (f'<div style="display:flex;flex-direction:column;align-items:center;gap:8px"><div style="width:{w}px;height:{h}px;border-radius:24px;background:{t["bg"]};color:{t["ink"]};border:1px solid {t["line"]};box-sizing:border-box;padding:14px;display:flex;flex-direction:column;justify-content:space-between;overflow:hidden">{inner}</div>'
            f'<span style="font-size:13px;color:#fff">{label}</span></div>')


def small(t, name, time, count, over="London", frac=.6):
    return (f'<div style="display:flex;justify-content:space-between;align-items:center;font-size:12px;color:{t["muted"]}"><span>{over}</span><span>{time}</span></div>'
            f'<div style="align-self:center">{arc(t, frac, DOTS, 136, 48)}</div>'
            f'<div><div style="font:600 21px/1.1 {SERIF};color:{t["goldt"]}">{name}</div><div style="font:600 30px/1.1 {SERIF};font-variant-numeric:tabular-nums">{count}</div></div>')


def strip_times(t, items, on):
    return '<div style="display:flex;justify-content:space-between">' + "".join(
        f'<div style="display:flex;flex-direction:column;align-items:center;gap:2px;padding:4px 7px;border-radius:10px;background:{t["goldsoft"] if n == on else "transparent"};color:{t["goldt"] if n == on else t["ink"]}"><span style="font-size:11px">{n}</span><span style="font-size:13px;font-weight:700;font-variant-numeric:tabular-nums">{v}</span></div>'
        for n, v in items) + "</div>"


def medium(t, name, count, items, on, over="London · 26 Jumada al-Akhirah"):
    return (f'<div style="font-size:12px;color:{t["muted"]}">{over}</div>'
            f'<div style="display:flex;justify-content:space-between;align-items:baseline"><span style="font:600 24px {SERIF};color:{t["goldt"]}">{name}</span><span style="font:600 34px {SERIF};font-variant-numeric:tabular-nums">{count}</span></div>'
            + strip_times(t, items, on))


def large(t):
    items = london(["past", "past", "now", "next", "later", "later"])
    r = "".join(
        f'<div style="display:flex;justify-content:space-between;align-items:center;height:34px;padding:0 10px;border-radius:9px;font-size:15px;font-weight:{700 if s in ("now", "next") else 500};background:{t["goldsoft"] if s == "now" else "transparent"};color:{t["goldt"] if s == "now" else t["dim"] if s == "past" else t["ink"]}"><span>{n}</span><span style="font-variant-numeric:tabular-nums">{v}</span></div>'
        for n, _, v, _, s in items)
    return (f'<div style="display:flex;justify-content:space-between;font-size:12px;color:{t["muted"]}"><span>London</span><span>26 Jumada al-Akhirah 1448</span></div>'
            f'<div style="display:flex;justify-content:space-between;align-items:baseline"><span style="font:600 22px {SERIF};color:{t["goldt"]}">Asr in</span><span style="font:600 38px {SERIF};font-variant-numeric:tabular-nums">57:12</span></div>'
            f'<div>{r}</div>')


def panel(title, inner, w, bg="radial-gradient(circle at 30% 10%,#46588F 0%,#17203F 80%)"):
    return (f'<div style="display:flex;flex-direction:column;gap:12px;width:{w}px"><h2 style="margin:0;font:600 19px {SANS}">{title}</h2>'
            f'<div style="border-radius:28px;background:{bg};padding:28px;display:flex;flex-direction:column;align-items:center;gap:22px;color:#fff;box-sizing:border-box">{inner}</div></div>')


def ring(frac, inner, size=76):
    import math
    r = size / 2 - 5
    c = 2 * math.pi * r
    return (f'<div style="position:relative;width:{size}px;height:{size}px;border-radius:50%;background:rgba(255,255,255,.14)">'
            f'<svg width="{size}" height="{size}" viewBox="0 0 {size} {size}" aria-hidden="true"><circle cx="{size/2}" cy="{size/2}" r="{r}" fill="none" stroke="rgba(255,255,255,.25)" stroke-width="5"/><circle cx="{size/2}" cy="{size/2}" r="{r}" fill="none" stroke="#fff" stroke-width="5" stroke-linecap="round" stroke-dasharray="{c*frac:.1f} {c:.1f}" transform="rotate(-90 {size/2} {size/2})"/></svg>'
            f'<div style="position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center;line-height:1.1">{inner}</div></div>')


def surfaces_board():
    t, l = D, L
    five = [("Fajr", "6:05"), ("Dhuhr", "11:57"), ("Asr", "1:37"), ("Magh", "3:55"), ("Isha", "5:33")]
    ram = [("Imsak", "6:08"), ("Fajr", "6:18"), ("Dhuhr", "1:29"), ("Iftar", "7:30"), ("Isha", "8:41")]
    home = panel("Home Screen widgets",
                 f'<div style="display:flex;gap:22px">{widget(t, 170, 170, small(t, "Asr", "1:37 pm", "57:12"), "Next prayer")}{widget(l, 170, 170, small(l, "Isha", "5:33 pm", "1:12:40", frac=.9), "Light")}{widget(t, 170, 170, small(t, "Iftar", "7:30 pm", "2:20:00", "Ramadan 3", .82), "Ramadan")}</div>'
                 f'<div style="display:flex;gap:22px">{widget(t, 364, 170, medium(t, "Asr", "57:12", five, "Dhuhr"), "Today")}{widget(t, 364, 170, medium(t, "Iftar", "2:20:00", ram, "", "Kuala Lumpur · Ramadan 3"), "Today in Ramadan")}</div>'
                 f'{widget(t, 364, 382, large(t), "Large")}', 810)
    rect = ('<div style="width:172px;height:76px;border-radius:14px;background:rgba(255,255,255,.14);padding:8px 12px;box-sizing:border-box;display:flex;flex-direction:column;justify-content:center;line-height:1.25">'
            '<span style="font-weight:700;font-size:14px">Asr · 1:37 pm</span><span style="font-size:22px;font-weight:600;font-variant-numeric:tabular-nums">57:12</span><span style="font-size:12px">then Maghrib 3:55 pm</span></div>')
    lockp = panel("Lock Screen widgets",
                  f'<div style="font:600 16px {SANS}">Sun 6 · Asr in 0:57</div><div style="font:600 96px/1 {SANS}">12:39</div>'
                  f'<div style="display:flex;gap:14px;align-items:center">{ring(.4, "<span style=\'font-size:12px\'>Asr</span><span style=\'font-size:17px;font-weight:700\'>1:37</span>")}{rect}</div>'
                  f'<div style="font-size:13px;text-align:center;line-height:1.5">Inline above the clock · circular ring from the last prayer to the next · rectangular</div>', 430)
    bar = lambda pc: f'<div style="height:6px;border-radius:9px;background:rgba(255,255,255,.18)"><div style="width:{pc}%;height:6px;border-radius:9px;background:#E8B83A"></div></div>'
    la = (f'<div style="width:364px;box-sizing:border-box;padding:16px 18px;border-radius:24px;background:#10172E;color:#F3F1EA;display:flex;flex-direction:column;gap:10px">'
          f'<div style="display:flex;justify-content:space-between;align-items:center"><div style="display:flex;gap:10px;align-items:center"><img src="{IMG["icon"]}" alt="" style="width:34px;height:34px;border-radius:8px"><div style="line-height:1.2"><div style="font:600 20px {SERIF};color:#E8B83A">Asr</div><div style="font-size:12px;color:#AEB6C8">1:37 pm · London</div></div></div>'
          f'<div style="font:600 36px {SERIF};font-variant-numeric:tabular-nums">57:12</div></div>{bar(42)}<div style="display:flex;justify-content:space-between;font-size:11px;color:#AEB6C8"><span>Dhuhr 11:57</span><span>Asr 1:37</span></div></div>')
    island = lambda w, h, r, inner: f'<div style="width:{w}px;height:{h}px;border-radius:{r}px;background:#000;color:#fff;display:flex;align-items:center;justify-content:space-between;box-sizing:border-box;overflow:hidden">{inner}</div>'
    compact = island(250, 37, 20, f'<span style="display:flex;gap:6px;align-items:center;padding-left:12px;color:#E8B83A;font-weight:700;font-size:14px">{ic("today", 18, "#E8B83A")}Asr</span><span style="padding-right:14px;font-weight:600;font-size:14px;font-variant-numeric:tabular-nums">57:12</span>')
    minimal = f'<div style="display:flex;gap:8px;align-items:center">{island(126, 37, 20, "")}<div style="width:37px;height:37px;border-radius:50%;background:#000;display:flex;align-items:center;justify-content:center"><span style="font-size:12px;font-weight:700;color:#E8B83A">57m</span></div></div>'
    expanded = island(372, 160, 44, f'<div style="width:100%;padding:18px 24px;display:flex;flex-direction:column;gap:10px"><div style="display:flex;justify-content:space-between;align-items:flex-end"><div style="line-height:1.25"><div style="font:600 24px {SERIF};color:#E8B83A">Asr</div><div style="font-size:13px;color:#C3CBE4">1:37 pm · London</div></div><div style="font:600 40px/1 {SERIF};font-variant-numeric:tabular-nums">57:12</div></div>{bar(42)}<div style="display:flex;justify-content:space-between;font-size:12px;color:#C3CBE4"><span>Then Maghrib 3:55 pm</span><span>Qibla 119°</span></div></div>')
    cap = lambda s: f'<span style="font-size:13px">{s}</span>'
    live = panel("Live Activity and Dynamic Island", la + cap("Lock Screen") + compact + cap("Dynamic Island, compact") + minimal + cap("Minimal (beside another activity)") + expanded + cap("Expanded (long press). Tapping opens the app."), 440)
    inner = heading("Widgets, Lock Screen and Dynamic Island", "Countdowns tick by themselves from saved times, with no network. Widgets update the moment settings change. Notification designs are on the Adhan board.") + row(home, lockp, live, gap=21)
    page("Surfaces.dc.html", "Widgets and Live Activity", 1856, 1300, inner)


def side(t, on):
    items = "".join(
        f'<button style="display:flex;align-items:center;gap:8px;min-height:44px;padding:0 18px;border-radius:999px;border:0;background:{t["goldsoft"] if k == on else "transparent"};color:{t["goldt"] if k == on else t["muted"]};font:600 15px {SANS}">{ic(i, 20)}<span>{k}</span></button>'
        for k, i in (("Today", "today"), ("Qibla", "qibla"), ("Settings", "sliders")))
    return f'<div style="display:flex;justify-content:center;gap:6px">{items}</div>'


def coming(t):
    head = ["", "Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha"]
    data = [["Mon 7", "6:06", "7:49", "11:57", "1:37", "3:55", "5:32"], ["Tue 8", "6:08", "7:50", "11:57", "1:37", "3:55", "5:32"],
            ["Wed 9", "6:09", "7:51", "11:58", "1:37", "3:55", "5:32"], ["Thu 10", "6:10", "7:52", "11:58", "1:37", "3:54", "5:32"], ["Fri 11", "6:11", "7:53", "11:59", "1:37", "3:54", "5:31"]]
    grid = lambda cells, style: '<div style="display:grid;grid-template-columns:repeat(7,minmax(0,1fr));text-align:center;padding:7px 8px;' + style + '">' + "".join(f"<span>{c}</span>" for c in cells) + "</div>"
    return (f'<div style="background:{t["card"]};border:1px solid {t["line"]};border-radius:16px;padding:12px 0;font-size:13px;font-variant-numeric:tabular-nums">'
            f'<div style="font:600 18px {SERIF};padding:0 16px 6px">Coming days</div>' + grid(head, f'color:{t["muted"]};font-size:11px')
            + "".join(grid(r, f'border-top:1px solid {t["line"]}') for r in data) + "</div>")


def ipad_board():
    t = D
    items = london(["past", "past", "now", "next", "later", "later"])
    date = "Sun 6 December · 26 Jumada al-Akhirah 1448"
    big = hero(t, "Asr", "1:37 pm", "0:57:12", .60, DOTS, w=500, h=180)
    left = f'<div style="flex:1;min-width:0;display:flex;flex-direction:column;gap:12px">{placebar(t, "London", date)}{big}{rows(t, items, 50, 17)}{times_line(t, RP)}</div>'
    qcard = (f'<div style="background:radial-gradient(circle at 50% 45%,#25306A 0%,#0F1630 80%);border:1px solid {t["line"]};border-radius:16px;padding:16px;display:flex;align-items:center;gap:22px;justify-content:center">'
             f'{dial(220, 85, t=t)}<div style="display:flex;flex-direction:column;gap:6px"><div style="font:600 28px {SERIF}">Turn right 34°</div><div style="font-size:14px;color:{t["muted"]}">119° from north<br>4,794 km to Makkah</div></div></div>')
    right = f'<div style="flex:1;min-width:0;display:flex;flex-direction:column;gap:14px">{qcard}{coming(t)}</div>'
    land = f'<div style="flex:1;display:flex;flex-direction:column;gap:14px;padding:24px 24px 20px">{side(t, "Today")}<div style="display:flex;gap:20px">{left}{right}</div></div>'
    l = L
    pbig = hero(l, "Asr", "1:37 pm", "0:57:12", .60, DOTS, w=640, h=210)
    pq = (f'<div style="background:#10172E;color:#F3F1EA;border-radius:16px;padding:14px;display:flex;align-items:center;justify-content:center;gap:22px">{dial(170, 85, t=D)}<div><div style="font:600 26px {SERIF}">Turn right 34°</div><div style="font-size:14px;color:#AEB6C8">119° from north · 4,794 km</div></div></div>')
    port = f'<div style="flex:1;display:flex;flex-direction:column;gap:12px;padding:24px 28px 20px">{side(l, "Today")}{placebar(l, "London", date)}{pbig}{rows(l, items, 46, 17)}{times_line(l, RP)}{pq}</div>'
    inner = heading("iPad", "The same screens with the space used: times and Qibla side by side in landscape, stacked in portrait. In a narrow Split View it becomes the iPhone layout. Setup, Settings and the adhan screen appear as centred sheets. Vibrate is hidden on iPad.") + row(
        phone(land, t, "Landscape 11-inch, dark", "The Coming days table is an extra; keep or drop (see the overview). The Qibla card turns with the iPad.", 1194, 834, 34),
        phone(port, l, "Portrait, light", "", 834, 1194, 34))
    page("iPad.dc.html", "iPad layouts", 2212, 1640, inner)
