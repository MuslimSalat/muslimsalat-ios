"""Shared pieces for the MuslimSalat iOS mockups. Static markup only."""
import os, json

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "root")

IMG = {
    "body": "/_blob/29bfb448a025e3af85faf4e16d0d241c",
    "hub": "/_blob/cafede9b6057a18ec1af530c86561d74",
    "kaaba": "/_blob/eb129c33a62de50387ebcbf4247cd9ea",
    "needle": "/_blob/58ce18fda02e7f148867c2701227cf6e",
    "rete": "/_blob/d045ec0d81751b670d3b08f231f726ac",
    "throne": "/_blob/d30102739806c0cffe1f6ba31ff83909",
    "icon": "/_blob/4de2b1e57cd13f14eb09bf91ce1a1d77",
}

SERIF = "'Fraunces', Georgia, serif"
SANS = "-apple-system, 'SF Pro Text', 'Inter', system-ui, sans-serif"
AR = "'Amiri', 'Geeza Pro', serif"

DARK = dict(bg="#10172E", card="#1A2341", card2="#222C4F", line="#2E395F", ink="#F3F1EA", muted="#AEB6C8",
            dim="#8E97B2", gold="#E8B83A", goldt="#E8B83A", goldsoft="#322B14", goldline="#6B5520",
            ok="#9BD3AA", okbg="#173323", warnbg="#3A2C0E", warn="#FFDB8A", bar="#0C1226", onGold="#1A1400")
LIGHT = dict(bg="#FBFAF6", card="#FFFFFF", card2="#F4F1E9", line="#E7E2D6", ink="#1F1D18", muted="#5E5A50",
             dim="#737066", gold="#B8860B", goldt="#7A5A0C", goldsoft="#FBF3DE", goldline="#E4C56E",
             ok="#1E5A2B", okbg="#EAF4EC", warnbg="#FBF0D2", warn="#6A4C05", bar="#FFFFFF", onGold="#1A1400")


def svg(path, size=22, color="currentColor", sw=1.8):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" stroke="{color}" stroke-width="{sw}" '
            f'stroke-linecap="round" stroke-linejoin="round" aria-hidden="true" style="flex:none">{path}</svg>')


HEART = "M12 20s-8-4.9-8-11a4.5 4.5 0 0 1 8-2.8A4.5 4.5 0 0 1 20 9c0 6.100-8 11-8 11z"

P = {
    "adhan": '<path d="M4 9h3l5-4v14l-5-4H4z"/><path d="M15.5 9a4 4 0 0 1 0 6"/><path d="M18.5 6.5a8 8 0 0 1 0 11"/>',
    "chime": '<path d="M6 16V11a6 6 0 0 1 12 0v5l1.5 2h-15z"/><path d="M10 21h4"/>',
    "vibrate": '<rect x="8" y="4" width="8" height="16" rx="2"/><path d="M4 9v6M20 9v6M1.5 11v2M22.5 11v2"/>',
    "silent": '<rect x="3" y="6" width="18" height="12" rx="3"/><path d="M7 11h10M7 14h6"/>',
    "off": '<path d="M6 16V11a6 6 0 0 1 9-5.2M18 11v5l1.5 2H8"/><path d="M10 21h4M3 3l18 18"/>',
    "pin": '<path d="M12 21s-6.5-6-6.5-11.2a6.5 6.5 0 0 1 13 0C18.5 15 12 21 12 21z"/><circle cx="12" cy="9.8" r="2.3"/>',
    "search": '<circle cx="11" cy="11" r="6.5"/><path d="M16 16l5 5"/>',
    "right": '<path d="M9 5l7 7-7 7"/>',
    "down": '<path d="M6 9l6 6 6-6"/>',
    "back": '<path d="M15 5l-7 7 7 7"/>',
    "check": '<path d="M4 12.5l5 5L20 6.5"/>',
    "today": '<path d="M5 21V11a7 7 0 0 1 14 0v10"/><path d="M3 21h18M12 4V2.5"/>',
    "qibla": '<path d="M12 3l8 4v10l-8 4-8-4V7z"/><path d="M4 10l8 4 8-4"/>',
    "sliders": '<path d="M4 7h9M17 7h3M4 17h3M11 17h9"/><circle cx="15" cy="7" r="2.2"/><circle cx="9" cy="17" r="2.2"/>',
    "moon": '<path d="M19 14.5A8 8 0 0 1 9.5 5a8 8 0 1 0 9.500 9.500z"/>',
    "wifioff": '<path d="M3 3l18 18M5 11.500a11 11 0 0 1 4-2.500M2 8a15 15 0 0 1 4.500-2.800M12 5a15 15 0 0 1 10 3M14.5 9.600a11 11 0 0 1 4.500 1.900M8.500 15a6 6 0 0 1 6.500-.5"/><path d="M12 19h.01"/>',
    "warn": '<path d="M12 4l9 16H3z"/><path d="M12 10v4M12 17h.01"/>',
    "info": '<circle cx="12" cy="12" r="9"/><path d="M12 11v6M12 7.500h.01"/>',
    "clock": '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3.500 2"/>',
    "globe": '<circle cx="12" cy="12" r="9"/><path d="M3 12h18M12 3c3 3 3 15 0 18M12 3c-3 3-3 15 0 18"/>',
    "play": '<path d="M8 5l11 7-11 7z"/>',
    "stop": '<rect x="6" y="6" width="12" height="12" rx="2"/>',
    "heart": '<path d="M12 20s-8-4.9-8-11a4.5 4.5 0 0 1 8-2.8A4.5 4.5 0 0 1 20 9c0 6.100-8 11-8 11z"/>',
    "download": '<path d="M12 4v11M7 10.5l5 5 5-5M5 20h14"/>',
}


def ic(name, size=22, color="currentColor", sw=1.8):
    return svg(P[name], size, color, sw)


def phone(inner, t, title, note="", w=390, h=844, radius=52):
    return f'''<div style="display:flex;flex-direction:column;gap:12px;width:{w}px">
<h2 style="margin:0;font:600 19px/1.3 {SANS};color:#1F1D18">{title}</h2>
<div style="width:{w}px;height:{h}px;border-radius:{radius}px;overflow:hidden;position:relative;background:{t['bg']};color:{t['ink']};font:15px/1.4 {SANS};box-shadow:0 0 0 7px #05070F,0 22px 50px rgba(10,14,30,.28);display:flex;flex-direction:column;box-sizing:border-box">
{inner}
</div>
<p style="margin:8px 0 0;font:14px/1.5 {SANS};color:#4B473F">{note}</p>
</div>'''


def screen(body, t, tab=None, top=54, pad=16, gap=10):
    bar = tabbar(t, tab) if tab else ""
    return (f'<div style="flex:1;min-height:0;display:flex;flex-direction:column;gap:{gap}px;padding:{top}px {pad}px 8px;box-sizing:border-box">{body}</div>{bar}')


def tabbar(t, on):
    out = []
    for key, label, icon in (("today", "Today", "today"), ("qibla", "Qibla", "qibla"), ("settings", "Settings", "sliders")):
        c = t["goldt"] if key == on else t["dim"]
        w = 600 if key == on else 500
        out.append(f'<button style="flex:1;display:flex;flex-direction:column;align-items:center;gap:3px;background:none;border:0;padding:8px 0 0;color:{c};font:{w} 11px {SANS}">{ic(icon, 24)}<span>{label}</span></button>')
    return f'<div style="height:78px;flex:none;display:flex;background:{t["bar"]};border-top:1px solid {t["line"]}">{"".join(out)}</div>'


def placebar(t, place, date, chip=""):
    return f'''<div style="display:flex;flex-direction:column;gap:4px">
<div style="display:flex;justify-content:space-between;align-items:center;gap:8px">
<button style="display:flex;align-items:center;gap:8px;min-height:44px;padding:0 16px;border-radius:999px;border:1px solid {t['line']};background:{t['card']};color:{t['ink']};font:600 17px {SANS}">{ic('pin', 18, t['goldt'])}<span>{place}</span>{ic('down', 16, t['muted'])}</button>{chip}
</div>
<div style="font-size:13px;color:{t['muted']};padding-left:4px">{date}</div></div>'''


def arc(t, progress, dots, w=326, h=150):
    """The day drawn as an arch, as on the website: dots are prayers, the ring is now."""
    import math
    cx, cy, rx, ry = w / 2, h - 10, w / 2 - 14, h - 22
    def pt(f):
        a = math.pi * (1 - f)
        return cx + rx * math.cos(a), cy - ry * math.sin(a)
    sx, sy = pt(0)
    ex, ey = pt(1)
    nx, ny = pt(progress)
    s = f'<svg width="{w}" height="{h}" viewBox="0 0 {w} {h}" aria-hidden="true" style="display:block">'
    s += f'<path d="M{sx:.1f} {sy:.1f}A{rx} {ry} 0 0 1 {ex:.1f} {ey:.1f}" fill="none" stroke="{t["line"]}" stroke-width="6" stroke-linecap="round"/>'
    s += f'<path d="M{sx:.1f} {sy:.1f}A{rx} {ry} 0 0 1 {nx:.1f} {ny:.1f}" fill="none" stroke="{t["gold"]}" stroke-width="6" stroke-linecap="round"/>'
    for f in dots:
        x, y = pt(f)
        s += f'<circle cx="{x:.1f}" cy="{y:.1f}" r="4.5" fill="{t["gold"] if f <= progress else t["dim"]}"/>'
    s += f'<circle cx="{nx:.1f}" cy="{ny:.1f}" r="10" fill="{t["gold"]}" stroke="{t["card"]}" stroke-width="3"/></svg>'
    return s


def hero(t, name, time, count, progress, dots, label="Next prayer", strip="", w=326, h=150):
    return f'''<div style="background:{t['card']};border:1px solid {t['line']};border-radius:16px;padding:14px 12px 12px;display:flex;flex-direction:column;align-items:center;gap:6px">
<div style="position:relative;width:{w}px;height:{h}px">{arc(t, progress, dots, w, h)}
<div style="position:absolute;left:0;right:0;bottom:0;display:flex;flex-direction:column;align-items:center">
<div style="font:600 12px {SANS};letter-spacing:.08em;text-transform:uppercase;color:{t['goldt']}">{label}</div>
<div style="font:600 28px/1.15 {SERIF}">{name}</div>
<div style="font-size:15px;color:{t['muted']}">{time}</div></div></div>
<div style="font:600 54px/1.05 {SERIF};font-variant-numeric:tabular-nums;letter-spacing:-.01em">{count}</div>
{strip}</div>'''


def rows(t, items, rh=45, fs=16):
    """items: (name, sub, time, mode, state) state in past|now|next|later"""
    out = []
    for i, (name, sub, time, mode, state) in enumerate(items):
        col = t["ink"]
        bg = "transparent"
        weight = 500
        tag = ""
        if state == "past":
            col = t["dim"]
        if state == "now":
            bg, col, weight = t["goldsoft"], t["goldt"], 700
            tag = f'<span style="font:600 11px {SANS};letter-spacing:.06em;text-transform:uppercase">Now</span>'
        if state == "next":
            weight = 700
            tag = f'<span style="font:600 11px {SANS};letter-spacing:.06em;text-transform:uppercase;color:{t["muted"]}">Next</span>'
        border = f"border-top:1px solid {t['line']};" if i else ""
        subh = f'<span style="font:500 12px {SANS};color:{t["muted"] if state != "past" else t["dim"]}">{sub}</span>' if sub else ""
        btn = (f'<button aria-label="{name} alert: {mode}" style="width:44px;height:{min(rh,44)}px;display:flex;align-items:center;justify-content:center;background:none;border:0;color:{col if state in ("now",) else t["dim"] if state=="past" else t["muted"]}">{ic(mode, 20)}</button>'
               if mode else '<span style="width:44px"></span>')
        out.append(f'<div style="display:flex;align-items:center;gap:8px;height:{rh}px;padding:0 4px 0 14px;{border}background:{bg};color:{col};font-size:{fs}px;font-weight:{weight}">'
                   f'<span style="display:flex;align-items:baseline;gap:8px;flex:1;min-width:0;white-space:nowrap">{name} {subh}</span>{tag}'
                   f'<span style="font-variant-numeric:tabular-nums;min-width:70px;text-align:right">{time}</span>{btn}</div>')
    return f'<div style="background:{t["card"]};border:1px solid {t["line"]};border-radius:16px;overflow:hidden">{"".join(out)}</div>'


def btn(t, label, kind="gold", icon=None, h=52, full=True):
    styles = {
        "gold": f"background:{t['gold']};color:{t['onGold']};border:1px solid {t['gold']};",
        "plain": f"background:{t['card']};color:{t['ink']};border:1px solid {t['line']};",
        "text": f"background:none;color:{t['goldt']};border:1px solid transparent;",
    }[kind]
    i = ic(icon, 20) if icon else ""
    w = "width:100%;" if full else ""
    return f'<button style="{w}min-height:{h}px;padding:0 20px;border-radius:999px;display:flex;align-items:center;justify-content:center;gap:8px;font:600 16px {SANS};{styles}">{i}<span>{label}</span></button>'


def note_box(t, text, icon="info", kind="gold", extra=""):
    bg, fg = {"gold": (t["goldsoft"], t["ink"]), "warn": (t["warnbg"], t["warn"]), "ok": (t["okbg"], t["ok"])}[kind]
    return f'<div style="display:flex;gap:10px;padding:12px 14px;border-radius:14px;background:{bg};color:{fg};font-size:13px;line-height:1.45">{ic(icon, 20, fg)}<div style="display:flex;flex-direction:column;gap:6px;flex:1">{text}{extra}</div></div>'


def group(t, items, title="", foot="", mh=48):
    """items: (label, value, kind) kind in chev|check|none|on|offsw|plain"""
    out = []
    for i, it in enumerate(items):
        label, value, kind = it[:3]
        sub = it[3] if len(it) > 3 else ""
        icon = it[4] if len(it) > 4 else ""
        border = f"border-top:1px solid {t['line']};" if i else ""
        right = ""
        if kind == "chev":
            right = ic("right", 16, t["dim"])
        elif kind == "check":
            right = ic("check", 20, t["goldt"], 2.4)
        elif kind in ("on", "offsw"):
            on = kind == "on"
            right = (f'<button aria-label="{label} {"on" if on else "off"}" style="width:51px;height:31px;border-radius:999px;border:0;padding:2px;display:flex;justify-content:{"flex-end" if on else "flex-start"};background:{t["gold"] if on else t["line"]}">'
                     f'<span style="width:27px;height:27px;border-radius:50%;background:#fff;box-shadow:0 1px 3px rgba(0,0,0,.3)"></span></button>')
        s = f'<span style="font-size:12px;color:{t["muted"]};line-height:1.35">{sub}</span>' if sub else ""
        lead = ic(icon, 20, t["goldt"]) if icon else ""
        v = f'<span style="color:{t["muted"]};text-align:right;font-size:15px">{value}</span>' if value else ""
        out.append(f'<div style="display:flex;align-items:center;gap:10px;min-height:{mh}px;padding:4px 14px;box-sizing:border-box;{border}">{lead}<span style="display:flex;flex-direction:column;flex:1;min-width:0"><span style="font-size:16px">{label}</span>{s}</span>{v}{right}</div>')
    head = f'<div style="font:600 12px {SANS};letter-spacing:.06em;text-transform:uppercase;color:{t["muted"]};padding:0 14px 6px">{title}</div>' if title else ""
    tail = f'<div style="font-size:12px;line-height:1.45;color:{t["muted"]};padding:6px 14px 0">{foot}</div>' if foot else ""
    return f'<div>{head}<div style="background:{t["card"]};border:1px solid {t["line"]};border-radius:16px;overflow:hidden">{"".join(out)}</div>{tail}</div>'


def times_line(t, name, extra=""):
    e = f'<span>{extra}</span>' if extra else ""
    return f'<div style="display:flex;flex-direction:column;align-items:center;font-size:12px;line-height:1.35;color:{t["muted"]};text-align:center">{e}<button style="background:none;border:0;padding:3px 0;color:inherit;font:500 12px {SANS}">Times: {name}</button></div>'


RP = "Regent's Park Mosque (London Central Mosque)"
JAKIM = "JAKIM Malaysia (18° with 2 min ihtiyat)"
UQ = "Umm Al-Qura University, Makkah"


def nav(t, title, back="Settings"):
    b = f'<button style="display:flex;align-items:center;gap:2px;background:none;border:0;padding:0;min-height:44px;color:{t["goldt"]};font:500 16px {SANS}">{ic("back", 20)}<span>{back}</span></button>' if back else ""
    return f'<div style="display:flex;flex-direction:column">{b}<h3 style="margin:0;font:600 28px/1.2 {SERIF}">{title}</h3></div>'


def segmented(t, opts, on):
    out = "".join(
        f'<button style="flex:1;min-height:38px;border-radius:10px;border:0;font:{600 if o == on else 500} 14px {SANS};background:{t["gold"] if o == on else "transparent"};color:{t["onGold"] if o == on else t["ink"]}">{o}</button>'
        for o in opts)
    return f'<div style="display:flex;gap:3px;padding:3px;border-radius:12px;background:{t["card2"]}">{out}</div>'


def dial(size, heading, qibla=119.0, halo=False, mark=True, t=DARK):
    rot = lambda a: f"transform:rotate({a:.1f}deg)"
    def img(k, a, alt=""):
        return f'<img src="{IMG[k]}" alt="{alt}" style="position:absolute;left:0;top:0;width:{size}px;height:{size}px;{rot(a)}">'
    glow = "0 0 70px 36px rgba(255,208,100,.55)" if halo else "0 0 60px 12px rgba(120,150,255,.20)"
    inset = int(size * .09)
    h = f'<div role="img" aria-label="Qibla compass, Qibla {qibla:.0f} degrees from north" style="position:relative;width:{size}px;height:{size}px;flex:none">'
    h += f'<div style="position:absolute;left:{inset}px;top:{inset}px;width:{size-2*inset}px;height:{size-2*inset}px;border-radius:50%;box-shadow:{glow}"></div>'
    h += img("throne", -heading) + img("body", -heading) + img("rete", -heading + 24) + img("kaaba", qibla - heading) + img("needle", qibla - heading) + img("hub", 0)
    h += "</div>"
    if mark:
        h = f'<div style="display:flex;flex-direction:column;align-items:center;gap:4px"><div style="width:0;height:0;border-left:11px solid transparent;border-right:11px solid transparent;border-top:16px solid {t["gold"]}"></div>{h}</div>'
    return h


FONTS = ('<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Fraunces:opsz,wght@9..144,500;9..144,600&amp;family=Inter:wght@400;500;600;700&amp;family=Amiri:wght@400;700&amp;display=swap">')


def page(name, title, w, h, inner, bg="#ECE8DD"):
    html = f'''<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>{title}</title>
<script src="./support.js"></script>
</head>
<body>
<x-dc>
<helmet>
{FONTS}
<style>body{{margin:0}}a{{color:#7A5A0C}}a:hover{{color:#1F1D18}}button{{cursor:pointer}}</style>
</helmet>
<div style="width:{w}px;height:{h}px;box-sizing:border-box;padding:64px;background:{bg};font-family:{SANS};color:#1F1D18;display:flex;flex-direction:column;gap:36px;overflow:hidden">
{inner}
</div>
</x-dc>
<script type="text/x-dc" data-dc-script data-props='{{"$preview":{{"width":{w},"height":{h}}}}}'>
class Component extends DCLogic {{
renderVals() {{ return {{}}; }}
}}
</script>
</body>
</html>
'''
    os.makedirs(os.path.join(ROOT, "project"), exist_ok=True)
    with open(os.path.join(ROOT, "project", name), "w") as f:
        f.write(html)


def heading(title, sub):
    return f'<div style="display:flex;flex-direction:column;gap:8px"><h1 style="margin:0;font:600 44px/1.15 {SERIF}">{title}</h1><p style="margin:0;font:17px/1.5 {SANS};color:#4B473F;max-width:1100px">{sub}</p></div>'


def row(*cols, gap=56):
    return f'<div style="display:flex;gap:{gap}px;align-items:flex-start">{"".join(cols)}</div>'


def width_for(n):
    return 128 + n * 390 + (n - 1) * 56
