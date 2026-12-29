#!/usr/bin/env python3
"""Draw 6 exercises x 2 poses as SVG, render PNG with headless Chrome.
Usage: python3 tools/gen_images.py     (needs Google Chrome + Pillow)
Side view faces right, so the NEAR arm is the person's RIGHT arm.
"""
import math, os, subprocess, tempfile
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "images")
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
PX = 1200

BG, INK = "#FAF8F4", "#1A1A1A"
SKIN, SKIN_F = "#F5DCC6", "#E3C5AB"
SHIRT, SHIRT_F = "#FFFFFF", "#DDDDDA"
PANTS, PANTS_F = "#AEB8C2", "#8E99A5"
HAIR, WOOD, ACC = "#D4D4D2", "#E9DCC6", "#0B6E69"
LW = 9
FLOOR = 725
SHANK, THIGH, TORSO, UARM, FARM = 145, 145, 172, 108, 100
ANKLE = FLOOR - 32          # ankle height when the foot is flat

def P(p, ang, d):
    """Move d from p; ang in degrees from straight up, clockwise (right = 90)."""
    a = math.radians(ang)
    return (p[0] + d*math.sin(a), p[1] - d*math.cos(a))

def ik(a, b, l1, l2, side):
    """Middle joint between a and b. side=+1/-1 chooses the bend direction."""
    dx, dy = b[0]-a[0], b[1]-a[1]
    d = math.hypot(dx, dy)
    assert d <= l1+l2+0.5, f"target out of reach: {d:.0f} > {l1+l2}"
    x = (l1*l1 - l2*l2 + d*d) / (2*d)
    h = math.sqrt(max(0, l1*l1 - x*x)) * side
    return (a[0] + dx*x/d - dy*h/d, a[1] + dy*x/d + dx*h/d)

def cone(p, q, r1, r2):
    """Outline of two circles joined by tangents (a tapered capsule)."""
    d = math.hypot(q[0]-p[0], q[1]-p[1])
    if d < 1: return f"M{p[0]-r1:.1f},{p[1]:.1f}a{r1},{r1} 0 1 0 {2*r1},0a{r1},{r1} 0 1 0 {-2*r1},0Z"
    t = math.atan2(q[1]-p[1], q[0]-p[0]); b = math.acos((r1-r2)/d)
    pt = lambda c, r, s: (c[0]+r*math.cos(t+s*b), c[1]+r*math.sin(t+s*b))
    a1, a2, b2, b1 = pt(p,r1,1), pt(q,r2,1), pt(q,r2,-1), pt(p,r1,-1)
    return (f"M{a1[0]:.1f},{a1[1]:.1f}L{a2[0]:.1f},{a2[1]:.1f}"
            f"A{r2},{r2} 0 {int(r2>r1)} 0 {b2[0]:.1f},{b2[1]:.1f}L{b1[0]:.1f},{b1[1]:.1f}"
            f"A{r1},{r1} 0 {int(r1>=r2)} 0 {a1[0]:.1f},{a1[1]:.1f}Z")

def blob(paths, fill):
    """Union look: ink outline behind, then fill, so no lines show at joints."""
    d = " ".join(paths)
    return (f'<path d="{d}" fill="{INK}" stroke="{INK}" stroke-width="{2*LW}" stroke-linejoin="round"/>'
            f'<path d="{d}" fill="{fill}"/>')

def line(*pts, w=LW, c=INK):
    return (f'<polyline points="{" ".join(f"{x:.1f},{y:.1f}" for x,y in pts)}" fill="none" '
            f'stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>')

def box(x, y, w, h, fill=WOOD, r=5):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}" stroke="{INK}" stroke-width="{LW}"/>'

def shoe(ankle, tilt=0):
    """tilt>0 lifts the heel."""
    x, y = ankle
    return (f'<g transform="translate({x:.1f} {y:.1f}) rotate({tilt})">'
            f'<path d="M-22,-6 L20,-6 Q34,8 62,12 Q74,16 72,30 L-24,30 Q-30,10 -22,-6Z" fill="#FFFFFF" '
            f'stroke="{INK}" stroke-width="{LW}" stroke-linejoin="round"/>'
            f'<path d="M-24,24 L72,24" stroke="{INK}" stroke-width="{LW+4}"/></g>')

def dumbbell(c, ang=0):
    x, y = c
    return (f'<g transform="translate({x:.1f} {y:.1f}) rotate({ang})" stroke="{INK}" stroke-width="6">'
            f'<rect x="-34" y="-7" width="68" height="14" fill="#FFFFFF"/>'
            f'<rect x="-62" y="-25" width="32" height="50" rx="7" fill="{ACC}"/>'
            f'<rect x="30" y="-25" width="32" height="50" rx="7" fill="{ACC}"/></g>')

def arrow(p, q, bend=0):
    """Motion arrow, teal, with optional curve."""
    mx, my = (p[0]+q[0])/2, (p[1]+q[1])/2
    dx, dy = q[0]-p[0], q[1]-p[1]; d = math.hypot(dx, dy)
    c = (mx - dy/d*bend, my + dx/d*bend)
    t = math.atan2(q[1]-c[1], q[0]-c[0]); s = 34
    tip = (q[0]+s*0.75*math.cos(t), q[1]+s*0.75*math.sin(t))
    w = [(q[0]-8*math.cos(t)+s*0.8*math.cos(t+k), q[1]-8*math.sin(t)+s*0.8*math.sin(t+k)) for k in (math.pi/2, -math.pi/2)]
    return (f'<path d="M{p[0]:.1f},{p[1]:.1f}Q{c[0]:.1f},{c[1]:.1f} {q[0]:.1f},{q[1]:.1f}" fill="none" '
            f'stroke="{ACC}" stroke-width="16" stroke-linecap="round"/>'
            f'<polygon points="{tip[0]:.1f},{tip[1]:.1f} {w[0][0]:.1f},{w[0][1]:.1f} {w[1][0]:.1f},{w[1][1]:.1f}" fill="{ACC}"/>')

def leg(hip, ankle, far=False, tilt=0):
    k = ik(hip, ankle, THIGH, SHANK, -1)
    c = PANTS_F if far else PANTS
    return blob([cone(hip, k, 38, 27), cone(k, P(ankle, 0, 6), 27, 19)], c) + shoe(ankle, tilt)

def arm(sh, wrist, side, far=False, hand=None, grip=False):
    """hand: angle the fingers point to. side: elbow bend direction."""
    e = ik(sh, wrist, UARM, FARM, side)
    sk, st = (SKIN_F, SHIRT_F) if far else (SKIN, SHIRT)
    if hand is None:
        hand = 90 + math.degrees(math.atan2(wrist[1]-e[1], wrist[0]-e[0]))
    h = [cone(wrist, P(wrist, hand, 10), 17, 17)] if grip else [cone(wrist, P(wrist, hand, 24), 14, 11)]
    cuff = (sh[0]+(e[0]-sh[0])*0.72, sh[1]+(e[1]-sh[1])*0.72)
    return blob([cone(sh, e, 17, 16), cone(e, wrist, 16, 12)] + h, sk) + blob([cone(sh, cuff, 25, 23)], st)

def head_side(neck, ang):
    """Profile facing right; origin at the base of the neck."""
    return f'''<g transform="translate({neck[0]:.1f} {neck[1]:.1f}) rotate({ang})" stroke="{INK}" stroke-width="{LW}" stroke-linejoin="round" stroke-linecap="round">
<path d="M-18,8 L-20,-40 L18,-40 L18,8Z" fill="{SKIN}"/>
<path d="M-40,-78 Q-44,-128 4,-130 Q44,-128 45,-90 L58,-70 Q58,-63 47,-62 L46,-44 Q44,-28 24,-28 L4,-32 Q-32,-36 -40,-78Z" fill="{SKIN}"/>
<path d="M36,-116 Q20,-146 -14,-138 Q-56,-128 -52,-78 Q-48,-50 -28,-42 L-18,-62 L-10,-92 Q20,-94 36,-116Z" fill="{HAIR}"/>
<path d="M-14,-84 Q-2,-92 0,-78 Q0,-66 -10,-62" fill="{SKIN}" stroke-width="7"/>
<circle cx="29" cy="-84" r="14" fill="none" stroke-width="6"/><path d="M15,-85 L0,-88" stroke-width="6"/>
<circle cx="31" cy="-83" r="3" fill="{INK}" stroke-width="3"/>
<path d="M44,-47 Q34,-43 28,-50" fill="none" stroke-width="6"/><path d="M16,-62 Q21,-54 17,-46" fill="none" stroke-width="4"/></g>'''

def torso(hip, sh, ang):
    """Shirt body with a slightly fuller belly, hem over the trousers."""
    mid = P(P(hip, ang, 62), ang+90, 5)
    low = P(hip, ang, 14)
    top = P(sh, ang, -12)
    return blob([cone(low, mid, 41, 43), cone(mid, top, 43, 37)], SHIRT)

def person(hip, lean, ankle, near, far, ankle_f=None, tilt=0, head=None, hold=None, hold_far=None):
    """near/far = (wrist, bend side, hand angle, grip)."""
    sh = P(hip, lean, TORSO)
    s = arm(sh, far[0], far[1], True, far[2], far[3])
    if hold_far: s = dumbbell(*hold_far) + s
    s += leg(hip, ankle_f or (ankle[0]+16, ankle[1]), True, tilt)
    s += leg(hip, ankle, False, tilt)
    s += head_side(P(sh, lean, 16), lean*0.6 if head is None else head)
    s += torso(hip, sh, lean)
    if hold: s += dumbbell(*hold)
    s += arm(sh, near[0], near[1], False, near[2], near[3])
    return s

def table(x, w=210, y=425, inset=22):
    return box(x+inset, y+20, 16, FLOOR-y-20) + box(x+w-38, y+20, 16, FLOOR-y-20) + box(x, y, w, 24)

def wall(x, side):
    """Vertical wall with hatch marks on the outside."""
    s = line((x, 90), (x, FLOOR))
    return s + "".join(line((x, y), (x+side*26, y-26), w=5) for y in range(150, FLOOR, 72))

def chair(x):
    seat = FLOOR-172
    return (box(x, seat-190, 20, 190) + box(x+4, seat+18, 16, FLOOR-seat-18) +
            box(x+148, seat+18, 16, FLOOR-seat-18) + box(x, seat, 172, 22))

# --- exercises -------------------------------------------------------------
def sit(up):
    s = wall(130, -1) + chair(150)
    if not up:
        hip, a = (285, FLOOR-172-36), (420, ANKLE)
        sh = P(hip, 14, TORSO)
        return s + person(hip, 14, a, ((sh[0]+58, hip[1]-28), 1, 104, False), ((sh[0]+76, hip[1]-26), 1, 104, False), head=4)
    hip = (412, ANKLE-289); sh = P(hip, 1, TORSO)
    return s + person(hip, 1, (420, ANKLE), ((sh[0]+10, sh[1]+204), 1, 176, False), ((sh[0]+32, sh[1]+202), 1, 172, False), head=0) + arrow((585, 520), (585, 330))

def push(deep):
    s = wall(655, 1)
    a, th = (315, ANKLE), (26 if deep else 15.5)
    hip = P(a, th, 289); sh = P(hip, th, TORSO)
    w = (632, 285)
    p = person(hip, th, a, (w, 1, 5, False), ((632, 268), 1, 5, False), head=th*0.8)
    return s + p + (arrow((330, 215), (425, 215)) if deep else "")

def row(pull):
    hip, a = (285, ANKLE-268), (300, ANKLE)
    lean = 50; sh = P(hip, lean, TORSO)
    if pull:
        w = (sh[0]-62, sh[1]+92); side = 1
    else:
        w = (sh[0]+2, sh[1]+206); side = 1
    fist = P(w, 180, 10)
    p = person(hip, lean, a, (w, side, 180, True), ((572, 405), -1, 110, False), ankle_f=(345, ANKLE), head=28, hold=(fist, 0))
    return table(520) + p + (arrow((475, 590), (475, 480)) if pull else "")

def hinge(down):
    a = (400, ANKLE)
    if down:
        hip, lean, head = (298, ANKLE-262), 58, 34
        sh = P(hip, lean, TORSO); w = (sh[0]-8, sh[1]+204)
    else:
        hip, lean, head = (394, ANKLE-288), 1, 0
        sh = P(hip, lean, TORSO); w = (sh[0]+28, sh[1]+203)
    f = P(w, 180, 10)
    p = person(hip, lean, a, (w, 1, 180, True), ((w[0]+22, w[1]-4), 1, 180, True), head=head,
               hold=(f, 0), hold_far=((f[0]+22, f[1]-4), 0))
    return p + (arrow((215, 440), (115, 440)) if down else "")

def heel(up):
    t = 30 if up else 0
    a = (352, ANKLE)
    if up:                      # rotate the foot about the ball of the foot
        toe = (352+66, ANKLE+30); r = math.radians(t)
        dx, dy = a[0]-toe[0], a[1]-toe[1]
        a = (toe[0]+dx*math.cos(r)-dy*math.sin(r), toe[1]+dx*math.sin(r)+dy*math.cos(r))
    hip = (a[0]+8, a[1]-288); sh = P(hip, 5, TORSO)
    p = person(hip, 5, a, ((452, 398), 1, 112, False), ((468, 398), 1, 112, False), tilt=t, head=1)
    return table(430, 270, inset=110) + p + (arrow((262, 712), (262, 610)) if up else "")

def head_front(c):
    x, y = c
    return f'''<g transform="translate({x} {y})" stroke="{INK}" stroke-width="{LW}" stroke-linejoin="round" stroke-linecap="round">
<path d="M-18,8 L-18,-40 L18,-40 L18,8Z" fill="{SKIN}"/>
<circle cx="-44" cy="-78" r="10" fill="{SKIN}"/><circle cx="44" cy="-78" r="10" fill="{SKIN}"/>
<path d="M-43,-86 Q-46,-28 0,-26 Q46,-28 43,-86 Q42,-128 0,-128 Q-42,-128 -43,-86Z" fill="{SKIN}"/>
<path d="M-45,-84 Q-56,-140 0,-141 Q56,-140 45,-84 Q38,-106 22,-112 Q-10,-104 -30,-110 Q-42,-100 -45,-84Z" fill="{HAIR}"/>
<circle cx="-18" cy="-80" r="14" fill="none" stroke-width="6"/><circle cx="18" cy="-80" r="14" fill="none" stroke-width="6"/>
<path d="M-4,-81 L4,-81" stroke-width="6"/><circle cx="-18" cy="-79" r="3" fill="{INK}" stroke-width="3"/><circle cx="18" cy="-79" r="3" fill="{INK}" stroke-width="3"/>
<path d="M-13,-47 Q0,-38 13,-47" fill="none" stroke-width="6"/><path d="M-22,-59 Q-27,-52 -23,-44 M22,-59 Q27,-52 23,-44" fill="none" stroke-width="4"/></g>'''

def hold(load):
    """Front view: the person's right hand is on the viewer's left."""
    cx = 330; hipy = ANKLE-286; shy = hipy-TORSO
    s = table(490)
    legs = shoes = ""
    for sg in (-1, 1):
        ax = cx+sg*46
        shoes += (f'<path d="M{ax-24},{ANKLE-4} L{ax+24},{ANKLE-4} Q{ax+36+sg*6},{FLOOR-4} {ax+30+sg*8},{FLOOR-2} L{ax-30+sg*8},{FLOOR-2} Q{ax-36+sg*6},{FLOOR-4} {ax-24},{ANKLE-4}Z" '
                 f'fill="#FFFFFF" stroke="{INK}" stroke-width="{LW}" stroke-linejoin="round"/>')
    legs += "".join(blob([cone((cx+sg*31, hipy), (cx+sg*42, hipy+145), 36, 26), cone((cx+sg*42, hipy+145), (cx+sg*46, ANKLE-6), 26, 20)], PANTS) for sg in (-1, 1))
    body = blob([cone((cx-34, shy+12), (cx-24, hipy+4), 36, 42), cone((cx+34, shy+12), (cx+24, hipy+4), 36, 42), cone((cx-24, shy+90), (cx+24, shy+90), 42, 42)], SHIRT)
    rs, ls = (cx-60, shy+10), (cx+60, shy+10)
    rw = (cx-90, shy+214); fist = P(rw, 180, 10)
    s += legs + shoes + head_front((cx, shy-14)) + body
    if load:
        # neutral grip points at the viewer, so turn it slightly to stay readable
        s += dumbbell(fist, 0)
    s += arm(rs, rw, 1, hand=180, grip=load)
    s += arm(ls, (520, 398), -1, hand=115)
    if not load: s += dumbbell((632, 398))
    return s

ITEMS = [("01_chair_stand", sit), ("02_wall_pushup", push), ("03_dumbbell_row", row),
         ("04_hip_hinge", hinge), ("05_heel_raise", heel), ("06_weighted_stand", hold)]

def render(svg, png):
    with tempfile.TemporaryDirectory() as t:
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", f"--user-data-dir={t}",
                        "--force-device-scale-factor=1", f"--window-size={PX},{PX}", f"--screenshot={png}", "file://"+svg],
                       check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=60)
    im = Image.open(png).convert("RGB"); assert im.size == (PX, PX), im.size
    im.save(png, optimize=True); return im

def main():
    os.makedirs(os.path.join(OUT, "svg"), exist_ok=True)
    sheet = Image.new("RGB", (6*400, 2*400), BG)
    for i, (name, fn) in enumerate(ITEMS):
        for j, pose in enumerate(("start", "effort")):
            svg = os.path.join(OUT, "svg", f"{name}_{pose}.svg")
            body = f'<rect width="800" height="800" fill="{BG}"/>' + line((60, FLOOR), (740, FLOOR)) + fn(j == 1)
            with open(svg, "w") as f:
                f.write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{PX}" height="{PX}" viewBox="0 0 800 800">{body}</svg>\n')
            im = render(svg, os.path.join(OUT, f"{name}_{pose}.png"))
            sheet.paste(im.resize((400, 400), Image.LANCZOS), (i*400, j*400))
            print(name, pose)
    sheet.save(os.path.join(ROOT, "tools", "contact_sheet.png"))

if __name__ == "__main__":
    main()
