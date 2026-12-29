#!/usr/bin/env python3
"""Round 11: export the v3 characters and mountain banner into the asset catalog.
python3 tools/v11/export_assets.py      Drawings come unchanged from tools/v8."""
import json, os, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path[:0] = [os.path.join(ROOT, "tools", v) for v in ("v8", "v7", "v5", "v3")] + [os.path.join(ROOT, "tools")]
import ui
from PIL import Image
CAT = os.path.join(ROOT, "ParentStrength", "Resources", "Assets.xcassets")
tmp = tempfile.mkdtemp()

def scene(who):   # the window side is cropped by the phone, so export wide and let SwiftUI crop
    return ui.svgbox(ui.home_room(who), "10 -92 690 858", "", "xMidYMid slice")
def banner():
    return f'<svg width="100%" height="100%" viewBox="0 18 345 110" preserveAspectRatio="xMidYMid slice">{ui.alldefs(1.1)}{ui.mountains(345, 230, 5, True, False)}</svg>'

def html(name, body, w, h):
    p = os.path.join(tmp, name + ".html")
    open(p, "w").write(f'<!doctype html><meta charset="utf-8"><style>{ui.CSS}body{{width:{w}px;height:{h}px;overflow:hidden;background:#fff}}</style><div style="width:{w}px;height:{h}px">{body}</div>')
    return p
def save(name, png, jpeg):
    d = os.path.join(CAT, name + ".imageset"); os.makedirs(d, exist_ok=True)
    f = name + (".jpg" if jpeg else ".png")
    im = Image.open(png)
    im.save(os.path.join(d, f), quality=90) if jpeg else im.save(os.path.join(d, f), optimize=True)
    json.dump({"images": [{"filename": f, "idiom": "universal", "scale": "3x"}], "info": {"author": "xcode", "version": 1}}, open(os.path.join(d, "Contents.json"), "w"), indent=2)

jobs, out = [], []
def add(name, body, w, h, jpeg=True):
    png = os.path.join(tmp, name + ".png"); jobs.append((html(name, body, w, h), png, w, h, 3)); out.append((name, png, jpeg))
for who in ui.ORDER:
    add(f"v3_{who}_home", scene(who), 460, 572)
    for tone, bg in (("", "#DDE8EA"), ("_on", ui.SUN)):
        add(f"v3_{who}_pick{tone}", ui.bust(who, bg), 226, 146)
add("v3_mountains", banner(), 353, 118)
ui.shot(jobs, 4)
for o in out: save(*o)
print(len(out), "assets")
