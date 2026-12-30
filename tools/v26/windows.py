#!/usr/bin/env python3
"""Round 26: compiles the round 25 placements into Windows.json for WindowPage.swift. Nothing is dropped: baselines, rings, borders, state styles.
python3 tools/v26/windows.py"""
import json, os, re
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."); PL = os.path.join(ROOT, "validation", "round25", "placements"); IDX = os.path.join(ROOT, "validation", "round25", "index")
read = lambda f: json.load(open(os.path.join(PL, f)))["screens"]
marks, scenery, gate = read("marks.json"), read("scenery.json"), read("gate.json"); rooms = json.load(open(os.path.join(IDX, "rooms.json")))
WHO = "lan guo min qiang yue song zhen bo".split(); CHOICE = {40, 42, 43, 46, 61, 62}; TRAIN = {12, *range(20, 30)}; CAL = {50, 51, 71}
SKY = {k: v["sky"] for k, v in json.load(open(os.path.join(PL, "scenery.json")))["palette"].items()}
r2 = lambda v: round(v, 2)
def inside(b, x, y): return b["x"]-1 <= x <= b["x"]+b["w"]+1 and b["y"]-1 <= y <= b["y"]+b["h"]+1
def scene(n, kind, L):
    """The picture order of tools/v25/scenery_layers.py, with grow kept apart so the app can move the mountain."""
    e = (scenery.get(n) or gate[n])[kind]; cz = L.get("scenery") or []; z = min([p["z"] for p in cz] or [0]); last = 0; o = []
    top = max([p["z"] for p in L["pictures"] if p["name"].startswith("prop_")] or [z]); room = e.get("clip_of_room")
    def zof(l):
        m = [s for s in cz if s["x"]-6 <= l["x"]+l["w"]/2 <= s["x"]+s["w"]+6 and s["y"]-6 <= l["y"]+min(20, l["h"]/2) <= s["y"]+s["h"]+6]; return m[-1]["z"] if m else z
    for l in e["layers"]:
        if "fill" in l: o.append(dict(z=0, x=l["x"], y=l["y"], w=l["w"], h=l["h"], fill=SKY["23"], skies=[SKY[f"{t:02d}"] for t in range(24)])); continue
        if "slot" in l:
            if int(n[:2]) in TRAIN and l["slot"].startswith("shadow"):
                k = 1 if kind == "pro" else .575/.745; o.append(dict(z=z, name="pose", x=0, y=0 if k == 1 else r2(448-34+12-578*k), w=r2(393*k), h=r2(612*k)))
            continue
        q = dict(name=l["picture"], x=l["x"], y=l["y"], w=l["w"], h=l["h"]); c = l.get("clip")
        if l.get("grow") is not None and l["picture"].startswith("today"): q["grow"] = l["grow"]
        if l.get("hidden"): q["grow"] = 0
        if c: q["clip"] = dict(zip("xywh", c), radius=l.get("clip_corner_radius", 0))
        elif room and not l["picture"].startswith(("pane", "view_pane", "today_pane", "cloth")): q["clip"] = dict(zip("xywh", room["rect"]), radius=room["corner_radius"])
        if l["picture"].startswith("room_wall") and not c: q.update(w=rooms[q["name"]]["w"], h=rooms[q["name"]]["h"])
        if "curtain" in l["picture"]: q["z"] = top+.5
        else: last = max(zof(l), last); q["z"] = last
        o.append(q)
    return o
def ring(b):
    o = {}
    for s in b.get("shadows") or []:
        if s["inset"]: continue
        if s["blur"]: o["glow"] = dict(colour=s["colour"], y=s["y"], blur=s["blur"], spread=s["spread"])
        elif s["spread"] and s["y"]: o.setdefault("under", []).insert(0, dict(colour=s["colour"], y=s["y"], spread=s["spread"]))
        elif s["spread"]: o["ring"] = dict(colour=s["colour"], width=s["spread"])
        elif s["y"]: o["drop"] = dict(colour=s["colour"], y=s["y"])
    i = [s for s in b.get("shadows") or [] if s["inset"]]
    if len(i) == 2: o["inner"] = dict(colour=i[1]["colour"], inset=i[0]["spread"], width=r2(i[1]["spread"]-i[0]["spread"]))
    return o
NUDGE = os.path.join(ROOT, "tools", "v26", "nudge.json"); nudges = json.load(open(NUDGE)) if os.path.exists(NUDGE) else {}
def nudge(n, kind, l):
    """What tools/v26/shift.py --save measured, in points: iPhone and Chrome round text to pixels differently."""
    return nudges.get(f'{n}_{kind}|{l["text"]}|{r2(l["baseline"])}', (0, 0))
def snap(q, kind):
    """Chrome puts every edge on a whole pixel."""
    k = 2 if kind == "se" else 3; at = lambda v: int(v*k+.5)/k
    x, y = at(q["x"]), at(q["y"]); q.update(w=round(at(q["x"]+q["w"])-x, 3), h=round(at(q["y"]+q["h"])-y, 3), x=round(x, 3), y=round(y, 3))
out = {}
additional = json.load(open(os.path.join(ROOT, "tools", "v28", "pages.json")))
# Round 38: the quiet welcome takes the place of screen 01, and 05 and 06 offer the voice.
opening = json.load(open(os.path.join(ROOT, "tools", "v38", "pages.json"))); marks = {**{n: v for n, v in marks.items() if n != "01_first_launch"}, **opening["marks"]}; scenery.update(opening["scenery"])
for n, kinds in {**marks, **gate, **additional}.items():
    id = 96 if n.startswith("31b") else int(n[:2])
    for kind, L in kinds.items():
        items = [] if n in additional else scene(n, kind, L); boxes = []; faces = iter(WHO)
        for b in L["boxes"]:
            bd = b.get("border") or {}; q = {k: b[k] for k in ("x", "y", "w", "h", "z", "radius") if k in b}
            if "bottom" in bd: items.append(dict(x=b["x"], y=b["y"]+b["h"]-bd["bottom"]["width"], w=b["w"], h=bd["bottom"]["width"], z=b["z"]+(.8 if b["w"] > 300 else 0), fill=bd["bottom"]["colour"], key="自己写" if id == 61 and b["w"] < 300 else None));
            if b.get("fill"): q["fill"] = b["fill"]
            if "width" in bd: q.update(edge=bd["colour"], stroke=round(int(bd["width"]*(2 if kind == "se" else 3)+.01)/(2 if kind == "se" else 3), 3))   # Chrome rounds borders down to whole pixels
            q.update(ring(b)); key = b.get("button")
            if key == "": key = next(faces, None) if id == 4 else None
            if key: q["key"] = key; q["button"] = True; q["style"] = b.get("style")
            boxes.append(q)
        if id == 60:
            row = next(b for b in boxes if (b.get("key") or "").startswith("怎么叫")); boxes.append(dict(row, y=r2(row["y"]+row["h"]), key="这部手机给谁用", z=row["z"]))
        if id == 73:
            fields = [b for b in boxes if b["w"] > 300 and "key" not in b]
            for b, k in zip(fields, ("我叫TA", "TA的名字")): b.update(key=k, button=True)
        if id in (71, 73, 74, 94, 95): boxes.append(dict(x=10, y=56, w=112, h=58, z=99, key="返回", button=True))
        if id == 71: boxes += [dict(x=12, y=426, w=70, h=56, z=99, key="上月", button=True), dict(x=311, y=426, w=70, h=56, z=99, key="下月", button=True)]
        buttons = [b for b in boxes if b.get("button")]
        def owner(x, y): return next((b["key"] for b in reversed(buttons) if inside(b, x, y)), None)
        for b in boxes:
            if not b.get("button"):
                k = owner(b["x"]+b["w"]/2, b["y"]+b["h"]/2); b["key"] = k if k and any(q["key"] == k and b["w"] < q["w"] for q in buttons) else None
                card = next((q for q in buttons if q["key"] == k and q.get("stroke") and b["w"] > 200 and b["w"] < q["w"]), None)
                if card and not b.get("radius"): c = card["stroke"]; b["clip"] = dict(x=card["x"]+c, y=card["y"]+c, w=card["w"]-2*c, h=card["h"]-2*c, radius=card["radius"]-c)
                if id == 62 and b["w"] == 40: b["role"] = "disc"
            if set(b) - {"x", "y", "w", "h", "z", "radius", "key", "button", "style"} or b.get("button"): items.append(b)
        on = {b["key"] for b in buttons if id in CHOICE and b.get("fill") == "#1D3F72" and b.get("style") != "b1"}
        for p in L["pictures"]:
            if p["name"].startswith("seal_day_"): continue
            q = {k: p[k] for k in ("x", "y", "w", "h", "z", "name", "colour", "rotate", "clip") if p.get(k) is not None}; q["key"] = owner(p["x"]+p["w"]/2, p["y"]+p["h"]/2)
            if p["name"].startswith("icon_yes") and id in CHOICE:
                if id == 62: continue
                q["role"] = "check"
            items.append(q)
        if id == 62: items = [i for i in items if i.get("role") != "check"]
        ts = L["texts"]; index = 0
        for j, t in enumerate(ts):
            if t.get("picture") or (id in CAL and t["text"].isdigit()): continue
            q = dict(kind="t", z=t["z"], index=j, text=t["text"], size=t["size"], weight=t["weight"], colour=t["colour"], din=t["font"].startswith("DIN") or None, x=t["x"], y=t["y"], w=t["w"], h=t["h"],
                     align=t["align"], box=[t["box"]["x"], t["box"]["w"]], step=float(t["lineHeight"]) if t["lineHeight"] != "normal" else r2(t["size"]*1.4), lines=[[l["text"], r2(l["x"]+nudge(n, kind, l)[0]), l["w"], r2(l["baseline"]+nudge(n, kind, l)[1])] for l in t["lines"]], kern=float(t["letterSpacing"]) if t.get("letterSpacing") else None, key=owner(t["x"]+t["w"]/2, t["y"]+t["h"]/2) or t.get("inButton"))
            if t["align"] == "right": q["box"] = [r2(q["box"][0]+nudge(n, kind, t["lines"][0])[0]), q["box"][1]]
            if id == 75 and j > 5: q["index"] = j+2
            if id == 75 and 2 <= j <= 5: q["align"] = "center"; q["box"] = [t["x"]-10, t["w"]+20]
            if id == 70 and j in (2, 5, 8): q["after"] = 12                    # the status follows the name, whatever its length
            if id == 70 and j in (3, 6): q["align"] = "right"; q["box"] = [200, t["x"]+t["w"]-200]
            items.append(q)
        if id == 75:                                                         # two empty places and their frames
            d = [i for i in items if i.get("kind") == "t" and i["index"] in (4, 5)]; dx = d[1]["x"]-d[0]["x"]
            for n_ in (1, 2):
                l = d[1]["lines"][0]; items.append(dict(d[1], index=5+n_, x=r2(d[1]["x"]+n_*dx), box=[d[1]["box"][0]+n_*dx, d[1]["box"][1]], text="", lines=[["", l[1]+n_*dx, l[2], l[3]]]))
            for i_, b in enumerate(sorted((i for i in items if "edge" in i and i["w"] < 60), key=lambda b: b["x"])): b.update(role="digit", index=2+i_)
        cal = None
        if id in (50, 71) or id == 51:
            heads = [t for t in ts if t["text"] in "一二三四五六日" and len(t["text"]) == 1]; xs = [t["x"]+t["w"]/2 for t in heads]; digit = [t for t in ts if t["text"].isdigit()]
            col = {d: (d+0) % 7 for d in range(1, 32)}                    # December 2026 starts on a Tuesday: 1 is column 1
            row = lambda d: (d)//7
            base = {}
            for t in digit: base.setdefault(row(int(t["text"])), t["lines"][0]["baseline"])
            ks = sorted(base); dy = (base[ks[-1]]-base[ks[0]])/(ks[-1]-ks[0]); seals = {int(re.match(r"seal_day_(\d+)_", p["name"])[1]): p for p in L["pictures"] if p["name"].startswith("seal_day_")}
            px = 1/(2 if kind == "se" else 3); cal = dict(x0=r2(xs[0]), dx=r2((xs[-1]-xs[0])/6), base=r2(base[ks[0]]-ks[0]*dy+({71: -px, 50: px, 51: px}[id] if kind == "pro" else px/2)), dy=r2(dy), size=digit[0]["size"], weight=digit[0]["weight"], colours=sorted({t["colour"] for t in digit}), future=next(t["colour"] for t in digit if t["text"] == "31"))
            if seals:
                d, p = next(iter(seals.items())); cal.update(seal=p["w"], sx=r2(p["x"]+p["w"]/2-xs[col[d]]), sy=r2(p["y"]+p["h"]/2-(cal["base"]+row(d)*dy)), name=re.sub(r"_\d+_(past|today)", r"_<d>_<s>", p["name"], count=1))
        for i in items:
            if i.get("kind") != "t" and i.get("name") != "pose" and not i.get("rotate"): snap(i, kind)
            if i.get("clip") and i.get("name") != "pose": i["clip"] = dict(i["clip"]); snap(i["clip"], kind)
            for k in [k for k, v in i.items() if v is None]: del i[k]
        out[f"{id}{kind}"] = dict(bg=L["background"], items=sorted(items, key=lambda i: i["z"]), on=sorted(on), **({"cal": cal} if cal else {}))
        if cal: print(n, kind, cal)
        if on: print(n, kind, "chosen in the design:", on)
import sys
sys.path.insert(0, os.path.join(ROOT, "tools", "v28"))
from compile import customize
customize(out)
json.dump(out, open(os.path.join(ROOT, "design", "ParentStrength", "Resources", "Windows.json"), "w"), ensure_ascii=False, separators=(",", ":")); print(len(out), "layouts", os.path.getsize(os.path.join(ROOT, "design", "ParentStrength", "Resources", "Windows.json"))//1024, "KB")
