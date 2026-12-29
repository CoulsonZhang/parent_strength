"""V3 illustrations: flat colour-block figures, after radio-calisthenics wall charts.
Reuses the joint maths in ../gen_images.py; every shape is drawn here. All return SVG fragments.
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from gen_images import P, ik, cone, TORSO, ANKLE, FLOOR, THIGH, SHANK, UARM, FARM

NAVY, BLUE, SKY = "#14305E", "#1F58A6", "#DCE8F4"
SUN, LEAF, WHITE = "#F3B73F", "#2C7355", "#FFFFFF"
SKIN, SKIN_D = "#EDBB95", "#D79E76"
WOOD, WOOD_D = "#C68B52", "#9E6A38"
SILVER, SILVER_D = "#B4BDC8", "#98A3B0"

CAST = {  # shirt, shirt shade, trousers, trousers shade, hair style
    "lan": ("#2C7355", "#1E5840", "#1D3A6B", "#132A52", "curl"),
    "guo": ("#1F6CB5", "#15528E", "#4A5568", "#363F50", "short"),
    "zhen": ("#8A4B7D", "#6D3862", "#2D3A57", "#1F2941", "bun"),
}

def shp(paths, fill, edge=None, w=0):
    d = " ".join(paths) if isinstance(paths, list) else paths
    s = f' stroke="{edge}" stroke-width="{w}" stroke-linejoin="round"' if edge else ""
    return f'<path d="{d}" fill="{fill}"{s}/>'

def head(neck, ang, hair):
    curls = "".join(f'<circle cx="{x}" cy="{y}" r="{r}"/>' for x, y, r in
        [(-30,-62,17),(-41,-84,19),(-38,-108,20),(-20,-127,20),(4,-134,19),(26,-126,16),(-14,-100,26),(-20,-76,20)])
    H = {
      "curl": f'<g fill="{SILVER}">{curls}</g><path d="M-26,-112 q12,-14 26,-10 M-34,-84 q8,-8 16,-6" stroke="{SILVER_D}" stroke-width="5" fill="none" stroke-linecap="round"/>',
      "short": f'<path d="M34,-114 C28,-140 -8,-146 -28,-130 C-48,-114 -46,-78 -34,-58 L-20,-58 C-16,-66 -20,-78 -14,-88 C-8,-98 -6,-108 4,-112 C14,-114 24,-110 34,-114Z" fill="{SILVER}"/>',
      "bun": f'<circle cx="-50" cy="-106" r="19" fill="{SILVER_D}"/><path d="M36,-108 C32,-140 -6,-146 -28,-130 C-48,-114 -46,-82 -32,-58 L-18,-64 C-18,-84 -6,-104 36,-108Z" fill="{SILVER}"/>',
    }[hair]
    return f'''<g transform="translate({neck[0]:.1f} {neck[1]:.1f}) rotate({ang:.1f})">
<path d="M-20,16 L-19,-48 L18,-40 L20,16Z" fill="{SKIN_D}"/>
<path d="M-32,-80 C-34,-120 -10,-133 8,-131 C32,-129 43,-112 43,-93 C44,-86 55,-75 55,-70 C55,-66 50,-65 47,-64 C48,-56 47,-49 42,-43 C35,-33 18,-31 6,-34 C-18,-38 -31,-54 -32,-80Z" fill="{SKIN}"/>
{H}
<ellipse cx="-9" cy="-73" rx="9" ry="12" fill="{SKIN_D}"/>
<circle cx="22" cy="-58" r="8" fill="#E58F74" opacity=".45"/>
<g fill="none" stroke="{NAVY}" stroke-linecap="round"><circle cx="30" cy="-83" r="12.5" stroke-width="4.5"/><path d="M17,-85 L-6,-82" stroke-width="4.5"/>
<path d="M46,-50 Q37,-44 30,-49" stroke-width="4.5"/></g><circle cx="33" cy="-82" r="3.8" fill="{NAVY}"/></g>'''

def shoe(a, tilt=0, far=False):
    c, sole = ("#D3D9E1", "#7E8A9A") if far else ("#F3F5F7", NAVY)
    return (f'<g transform="translate({a[0]:.1f} {a[1]:.1f}) rotate({tilt})"><path d="M-23,-8 L20,-8 Q30,8 58,12 Q74,15 73,26 L-25,26 Q-29,8 -23,-8Z" fill="{c}" stroke="{sole}" stroke-width="4"/>'
            f'<path d="M-24,27 L72,27" stroke="{sole}" stroke-width="10" stroke-linecap="round"/><path d="M24,-3 L38,8" stroke="{SUN}" stroke-width="7" stroke-linecap="round"/></g>')

def dumbbell(c, far=False):
    k = "#5B6C88" if far else NAVY
    return (f'<g transform="translate({c[0]:.1f} {c[1]:.1f})"><rect x="-34" y="-6" width="68" height="12" fill="#8C99AB"/>'
            + "".join(f'<rect x="{x}" y="{-h/2}" width="{w}" height="{h}" rx="6" fill="{k}"/>' for x, w, h in [(-50,20,54),(-64,12,36),(30,20,54),(52,12,36)]) + '</g>')

def person(who, hip, lean, ankle, near, far, ankle_f=None, tilt=0, head_a=None, hold=None, hold_far=None):
    top, top_d, leg, leg_d, hair = CAST[who]
    sh = P(hip, lean, TORSO)
    def limb(a, c, t, isfar):
        k = ik(hip, a, THIGH, SHANK, -1)
        return shoe(a, t, isfar) + shp([cone(hip, k, 38, 28), cone(k, P(a, 0, 2), 28, 21)], c)
    def arm(spec, isfar):
        w, side, hand, grip = spec
        e = ik(sh, w, UARM, FARM, side); sk = SKIN_D if isfar else SKIN
        if hand is None: hand = 90 + math.degrees(math.atan2(w[1]-e[1], w[0]-e[0]))
        h = cone(w, P(w, hand, 10), 18, 17) if grip else cone(w, P(w, hand, 24), 14, 10)
        cuff = (sh[0]+(e[0]-sh[0])*.74, sh[1]+(e[1]-sh[1])*.74)
        s = shp([cone(sh, e, 17, 17), cone(e, w, 17, 12), h], sk)
        sl = cone(sh, cuff, 27, 25)
        return s + (shp(sl, top_d) if isfar else shp(sl, top_d, top_d, 9) + shp(sl, top))
    s = arm(far, True)
    if hold_far: s = dumbbell(hold_far, True) + s
    s += limb(ankle_f or (ankle[0]+18, ankle[1]), leg_d, tilt, True) + limb(ankle, leg, tilt, False)
    s += head(P(sh, lean, 14), lean*.6 if head_a is None else head_a, hair)
    mid = P(P(hip, lean, 62), lean+90, 4)
    s += shp([cone(P(hip, lean, 10), mid, 41, 43), cone(mid, P(sh, lean, -10), 43, 38)], top)
    s += shp(cone(P(sh, lean, 20), P(sh, lean, 24), 20, 20), top)
    if hold: s += dumbbell(hold)
    return s + arm(near, False)

def rect(x, y, w, h, c, r=4): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{c}"/>'
def table(x, w=210, y=425, inset=20):
    return rect(x+inset, y+14, 16, FLOOR-y-14, WOOD_D) + rect(x+w-36, y+14, 16, FLOOR-y-14, WOOD_D) + rect(x, y, w, 22, WOOD, 8)
def chair(x):
    s = FLOOR-172
    return (rect(x+4, s+12, 15, FLOOR-s-12, WOOD_D) + rect(x+148, s+12, 15, FLOOR-s-12, WOOD_D) + rect(x+4, s+92, 150, 11, WOOD_D)
            + rect(x, s-196, 19, 214, WOOD, 8) + rect(x, s, 174, 21, WOOD, 8))
def arrow(p, q):
    t = math.atan2(q[1]-p[1], q[0]-p[0]); s = 40
    a, b = [(q[0]-s*math.cos(t+k), q[1]-s*math.sin(t+k)) for k in (.72, -.72)]
    return (f'<path d="M{p[0]},{p[1]} L{q[0]},{q[1]} M{a[0]:.1f},{a[1]:.1f} L{q[0]},{q[1]} L{b[0]:.1f},{b[1]:.1f}" fill="none" stroke="{BLUE}" stroke-width="17" stroke-linecap="round" stroke-linejoin="round"/>')

def sit(up, who="lan", props=True):
    s = chair(150) if props else ""
    if not up:
        hip = (285, FLOOR-172-36); sh = P(hip, 8, TORSO)
        return s + person(who, hip, 8, (420, ANKLE), ((sh[0]+72, hip[1]-26), 1, 104, False), ((sh[0]+92, hip[1]-24), 1, 104, False), head_a=2)
    hip = (412, ANKLE-289); sh = P(hip, 1, TORSO)
    return s + person(who, hip, 1, (420, ANKLE), ((sh[0]+10, sh[1]+204), 1, 176, False), ((sh[0]+32, sh[1]+202), 1, 172, False), head_a=0) + arrow((590, 540), (590, 340))
def push(deep, who="lan"):
    a, th = (315, ANKLE), (26 if deep else 15.5)
    hip = P(a, th, 289); sh = P(hip, th, TORSO)
    return (rect(655, 60, 60, FLOOR-60, "#B9CBDF", 0) + person(who, hip, th, a, ((632, 285), 1, 5, False), ((632, 268), 1, 5, False), head_a=th*.8)
            + (arrow((290, 230), (420, 230)) if deep else ""))
def row(pull, who="lan"):
    hip = (285, ANKLE-268); sh = P(hip, 50, TORSO)
    w = (sh[0]-62, sh[1]+92) if pull else (sh[0]+2, sh[1]+206)
    return (table(520) + person(who, hip, 50, (300, ANKLE), (w, 1, 180, True), ((572, 405), -1, 110, False), ankle_f=(345, ANKLE), head_a=28, hold=P(w, 180, 10))
            + (arrow((490, 610), (490, 480)) if pull else ""))
def hinge(down, who="lan"):
    hip, lean, h = ((298, ANKLE-262), 58, 34) if down else ((394, ANKLE-288), 1, 0)
    sh = P(hip, lean, TORSO); w = (sh[0]-8, sh[1]+204) if down else (sh[0]+28, sh[1]+203); f = P(w, 180, 10)
    return (person(who, hip, lean, (400, ANKLE), (w, 1, 180, True), ((w[0]+22, w[1]-4), 1, 180, True), head_a=h, hold=f, hold_far=(f[0]+22, f[1]-4))
            + (arrow((215, 440), (95, 440)) if down else ""))
def heel(up, who="lan"):
    t, a = (30 if up else 0), (352, ANKLE)
    if up:
        toe, r = (418, ANKLE+30), math.radians(t); dx, dy = a[0]-toe[0], a[1]-toe[1]
        a = (toe[0]+dx*math.cos(r)-dy*math.sin(r), toe[1]+dx*math.sin(r)+dy*math.cos(r))
    hip = (a[0]+8, a[1]-288)
    return (table(430, 270, inset=110) + person(who, hip, 5, a, ((452, 398), 1, 112, False), ((468, 398), 1, 112, False), tilt=t, head_a=1)
            + (arrow((255, 715), (255, 600)) if up else ""))

def mug(top="", big="", bottom="", chips=True):
    """Enamel mug, 400 x 360 box."""
    c = f'<path d="M66,262 q9,-10 15,1 q7,9 -3,14 q-12,3 -12,-15Z M262,322 q10,-6 16,2 q-4,10 -14,8Z" fill="{NAVY}"/>' if chips else ""
    return f'''<ellipse cx="180" cy="342" rx="150" ry="13" fill="{NAVY}" opacity=".14"/>
<path d="M296,112 C372,96 392,150 384,196 C376,244 340,262 292,254" fill="none" stroke="{NAVY}" stroke-width="35" stroke-linecap="round"/>
<path d="M296,112 C372,96 392,150 384,196 C376,244 340,262 292,254" fill="none" stroke="#fff" stroke-width="20" stroke-linecap="round"/>
<path d="M44,52 L54,310 Q56,338 84,340 L276,340 Q304,338 306,310 L316,52Z" fill="#fff"/>
<path d="M252,60 L316,60 L306,310 Q304,338 276,340 L236,340 Q250,200 252,60Z" fill="#E6EDF5"/>
<path d="M54,306 Q56,338 84,340 L276,340 Q304,338 306,306" fill="none" stroke="{NAVY}" stroke-width="9" stroke-linecap="round"/>
<ellipse cx="180" cy="52" rx="136" ry="25" fill="#BFD0E3" stroke="{NAVY}" stroke-width="15"/>{c}
<g text-anchor="middle" fill="{NAVY}"><text x="176" y="128" font-size="31" font-weight="600" font-family="PingFang SC">{top}</text>
<text x="176" y="250" font-size="136" font-weight="700" font-family="DIN Alternate">{big}</text>
<text x="176" y="296" font-size="31" font-weight="600" font-family="PingFang SC">{bottom}</text></g>'''

POSES = [("chair_stand", sit), ("wall_pushup", push), ("dumbbell_row", row), ("hip_hinge", hinge), ("heel_raise", heel)]
