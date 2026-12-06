#!/usr/bin/env python3
"""Render every mockup board to docs/design/<Board>.png with headless Chrome.

    python3 design/build.py && python3 design/export.py
"""
import json, os, re, shutil, subprocess, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "docs", "design")
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
ASSETS = os.path.join(HERE, "assets")

from lib import IMG, ROOT  # noqa: E402

FILES = {"icon": "icon-512.png"}


def main():
    boards = json.load(open(os.path.join(ROOT, "project", "canvas.json")))["boards"]
    os.makedirs(OUT, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        for name, b in boards.items():
            html = open(os.path.join(ROOT, "project", name)).read()
            for key, url in IMG.items():
                local = os.path.join(ASSETS, FILES.get(key, key + ".webp"))
                html = html.replace(url, "file://" + local)
            html = re.sub(r'<script src="\./support\.js"></script>', "", html)
            page = os.path.join(tmp, name.replace(".dc.html", ".html"))
            open(page, "w").write(html)
            png = os.path.join(OUT, name.replace(".dc.html", ".png"))
            subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
                            "--user-data-dir=" + os.path.join(tmp, "chrome"), "--allow-file-access-from-files",
                            "--virtual-time-budget=6000", f"--window-size={b['w']},{b['h']}", "--screenshot=" + png, "file://" + page],
                           check=True, capture_output=True, timeout=90)
            print(name, b["w"], b["h"], os.path.getsize(png))


if __name__ == "__main__":
    main()
