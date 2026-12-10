import json, os, re, shutil, subprocess, sys, tempfile
A = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))  # this repo
# The website's static art (not in this repo). Set MS_WEB_STATIC to point elsewhere.
S = os.environ.get("MS_WEB_STATIC", os.path.normpath(os.path.join(A, "..", "..", "v5", "internal", "web", "static")))
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
def imageset(catalog, name, src):
    d = os.path.join(catalog, name + ".imageset"); os.makedirs(d, exist_ok=True)
    if src.endswith(".webp"):
        subprocess.run(["dwebp", "-quiet", src, "-o", os.path.join(d, name + ".png")], check=True)
    else:
        shutil.copy(src, os.path.join(d, name + ".png"))
    json.dump({"images": [{"filename": name + ".png", "idiom": "universal"}], "info": {"author": "xcode", "version": 1}}, open(os.path.join(d, "Contents.json"), "w"), indent=2)
def render(out, size, box, ground):
    svg = open(S + "/icon.svg").read()
    svg = svg.replace('viewBox="5 -14 590 590"', f'viewBox="{box}" width="{size}" height="{size}"', 1)
    if ground:
        x, y, w, h = box.split()
        svg = svg.replace(">", f'><rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{ground}"/>', 1)
    with tempfile.TemporaryDirectory() as t:
        p = os.path.join(t, "i.html"); open(p, "w").write('<!doctype html><meta charset="utf-8"><body style="margin:0;background:transparent">' + svg)
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--user-data-dir=" + t + "/p", "--default-background-color=00000000",
                        "--virtual-time-budget=4000", f"--window-size={size},{size}", "--screenshot=" + out, "file://" + p], check=True, capture_output=True, timeout=120)
cat = A + "/Shared/Assets.xcassets"
os.makedirs(cat, exist_ok=True)
json.dump({"info": {"author": "xcode", "version": 1}}, open(cat + "/Contents.json", "w"))
for n in ["throne", "body", "rete", "kaaba", "needle", "hub"]:
    imageset(cat, "qibla-" + n, A + "/design/assets/" + n + ".webp")
render("logo.png", 600, "5 -14 590 590", None)
imageset(cat, "logo", "logo.png")
icon = A + "/App/Assets.xcassets/AppIcon.appiconset"; os.makedirs(icon, exist_ok=True)
json.dump({"info": {"author": "xcode", "version": 1}}, open(A + "/App/Assets.xcassets/Contents.json", "w"))
render("icon-rgba.png", 1024, "-40 -52 680 680", "#10172E")
subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", "icon-rgba.png", "-pix_fmt", "rgb24", icon + "/icon-1024.png"], check=True)
json.dump({"images": [{"filename": "icon-1024.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"}], "info": {"author": "xcode", "version": 1}}, open(icon + "/Contents.json", "w"), indent=2)
def color(name, light, dark):
    d = os.path.join(cat, name + ".colorset"); os.makedirs(d, exist_ok=True)
    def c(h): return {"color-space": "srgb", "components": {"red": "0x" + h[0:2], "green": "0x" + h[2:4], "blue": "0x" + h[4:6], "alpha": "1.000"}}
    json.dump({"colors": [{"idiom": "universal", "color": c(light)}, {"idiom": "universal", "color": c(dark), "appearances": [{"appearance": "luminosity", "value": "dark"}]}], "info": {"author": "xcode", "version": 1}}, open(d + "/Contents.json", "w"), indent=2)
color("LaunchBackground", "FBFAF6", "10172E")
color("AccentColor", "7A5A0C", "E8B83A")
