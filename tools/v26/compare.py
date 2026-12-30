#!/usr/bin/env python3
"""Round 26: real app captures against the clean design references.
python3 tools/v26/compare.py [name ...]    validation/round26/result.json, diff/*.png
raw   = share of pixels where any channel differs by more than 16/255 (the round 25 measure)
seen  = the same after a 1 pt blur on both, which ignores how iPhone and Chrome smooth an edge"""
import json, os, sys, concurrent.futures as cf
import io
from PIL import Image, ImageChops, ImageCms, ImageFilter
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "validation", "round26")
def share(a, b, t=16):
    r, g, c = ImageChops.difference(a, b).split(); m = ImageChops.lighter(ImageChops.lighter(r, g), c); h = m.histogram()
    return 100*sum(h[t+1:])/sum(h), m
def srgb(p):
    """Simulator captures are Display P3."""
    i = Image.open(p); c = i.info.get("icc_profile"); i = i.convert("RGB")
    return ImageCms.profileToProfile(i, ImageCms.ImageCmsProfile(io.BytesIO(c)), ImageCms.createProfile("sRGB")) if c else i
def one(f):
    n = f[:-4]; a = srgb(os.path.join(R, "app", f)); b = Image.open(os.path.join(R, "ref", f)).convert("RGB")
    assert a.size == b.size, (n, a.size, b.size)
    q = 2 if n.endswith("_se") else 3; raw, _ = share(a, b); bl = ImageFilter.BoxBlur(q/2); seen, m = share(a.filter(bl), b.filter(bl))
    d = Image.blend(b.convert("L").convert("RGB"), Image.new("RGB", b.size, "white"), .6); d.paste((220, 0, 40), mask=m.point(lambda v: 255 if v > 16 else 0))
    w = Image.new("RGB", (a.width*3, a.height)); [w.paste(p, (i*a.width, 0)) for i, p in enumerate((b, a, d))]
    w.resize((w.width*2//(q*2), w.height*2//(q*2))).save(os.path.join(R, "diff", f)); return n, round(raw, 2), round(seen, 2), m.point(lambda v: 255 if v > 16 else 0).getbbox()
if __name__ == "__main__":
    os.makedirs(os.path.join(R, "diff"), exist_ok=True); want = sys.argv[1:]
    refs = sorted(f for f in os.listdir(os.path.join(R, "ref")) if f.endswith(".png") and (not want or any(w in f for w in want))); have = set(os.listdir(os.path.join(R, "app")))
    with cf.ProcessPoolExecutor(6) as e: res = list(e.map(one, [f for f in refs if f in have]))
    if not want: json.dump({n: {"raw": r, "seen": s} for n, r, s, _ in res}, open(os.path.join(R, "result.json"), "w"), indent=0)
    for n, r, s, b in sorted(res, key=lambda q: -q[2]): print(f"{s:6.2f} {r:6.2f}  {n}  {b}")
    print(len(res), "compared, mean seen %.2f raw %.2f" % (sum(q[2] for q in res)/max(1, len(res)), sum(q[1] for q in res)/max(1, len(res))), "missing:", [f for f in refs if f not in have])
