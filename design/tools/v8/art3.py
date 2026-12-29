"""Round 8 characters: soft three-quarter figures on the old joint maths.

What changed against v7: the head is turned toward the viewer, the spine is a curve, joints are rounded,
every part of the figure sits at the same (low) level of detail, and nothing on the face is cut with a knife mark.
Scenery, mountains and wood still come from ../v7/art2.py, because the owner approved those."""
import math, os, sys, random, itertools
HERE = os.path.dirname(os.path.abspath(__file__)); TOOLS = os.path.dirname(HERE)
sys.path[:0] = [HERE, os.path.join(TOOLS, "v7"), TOOLS]
from gen_images import P, ik, FLOOR, ANKLE, THIGH, SHANK, UARM, FARM, TORSO
from art2 import cut, fill, rect, mountains, narcissus, chair, table, fleck, defs, ridge, RIDGES
_n = itertools.count()

# enamel theme, retuned to sit beside the mountain print
JI, JI_D, INK, SOFT = "#1D3F72", "#132C52", "#17243A", "#48566B"
CI, PAPER, SKY, SKY2, LINE = "#F5F5EF", "#FFFEFA", "#D6E4E7", "#B4CDD1", "#C6D3D6"
SUN, SHI, PINE, RED = "#F7E4B6", "#BC452A", "#2C5B55", "#9B1C1C"

def hx(c): return [int(c[i:i+2], 16) for i in (1, 3, 5)]
def mix(a, b, t): return "#" + "".join(f"{round(x+(y-x)*t):02X}" for x, y in zip(hx(a), hx(b)))
def shade(c, k=.20): return mix(c, "#3A2F55", k)
def lerp(p, q, t): return (p[0]+(q[0]-p[0])*t, p[1]+(q[1]-p[1])*t)
def pth(pts, close=True): return "M" + "L".join(f"{x:.1f},{y:.1f}" for x, y in pts) + ("Z" if close else "")
def ln(d, c, w=2.4, o=1): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" opacity="{o}"/>'
def smooth(pts):
    s = f"M{pts[0][0]:.1f},{pts[0][1]:.1f}"
    for i in range(len(pts)-1):
        a, b, c, d = pts[max(i-1, 0)], pts[i], pts[i+1], pts[min(i+2, len(pts)-1)]
        s += f"C{b[0]+(c[0]-a[0])/6:.1f},{b[1]+(c[1]-a[1])/6:.1f} {c[0]-(d[0]-b[0])/6:.1f},{c[1]-(d[1]-b[1])/6:.1f} {c[0]:.1f},{c[1]:.1f}"
    return s
def soft(pts, k=2):
    """Closed outline through every k-th point, so sampled edges never look faceted."""
    p = pts[::k]; n = len(p); s = f"M{p[0][0]:.1f},{p[0][1]:.1f}"
    for i in range(n):
        a, b, c, d = p[i-1], p[i], p[(i+1)%n], p[(i+2)%n]
        s += f"C{b[0]+(c[0]-a[0])/6:.1f},{b[1]+(c[1]-a[1])/6:.1f} {c[0]-(d[0]-b[0])/6:.1f},{c[1]-(d[1]-b[1])/6:.1f} {c[0]:.1f},{c[1]:.1f}"
    return s + "Z"
def form(d, c, dx=6, dy=-3, inner="", k=.17):
    """One soft shadow side, no outline."""
    i = next(_n)
    return f'<clipPath id="q{i}"><path d="{d}"/></clipPath><path d="{d}" fill="{shade(c,k)}"/><g clip-path="url(#q{i})"><path d="{d}" fill="{c}" transform="translate({dx} {dy})"/>{inner}</g>'

# ---------- soft geometry ----------
def bend(js, r=.5, n=10):
    """Polyline with rounded joints, so elbows and knees never make a corner."""
    out = [js[0]]
    for i in range(1, len(js)-1):
        a, b, c = js[i-1], js[i], js[i+1]; p, q = lerp(b, a, r), lerp(b, c, r)
        for k in range(n+1):
            t = k/n; out.append((p[0]*(1-t)**2+2*b[0]*t*(1-t)+q[0]*t*t, p[1]*(1-t)**2+2*b[1]*t*(1-t)+q[1]*t*t))
    out.append(js[-1]); dense = [out[0]]
    for p, q in zip(out, out[1:]):
        m = max(1, int(math.dist(p, q)/7)); dense += [lerp(p, q, k/m) for k in range(1, m+1)]
    return dense
def width(stops, t):
    for (a, u), (b, v) in zip(stops, stops[1:]):
        if t <= b:
            s = (t-a)/(b-a) if b > a else 0; s = s*s*(3-2*s); return [x+(y-x)*s for x, y in zip(u, v)]
    return list(stops[-1][1])
def ribbon(line, stops):
    """Left and right edges of a line with varying half widths. stops = [(t, (left, right))]."""
    L = [0]
    for p, q in zip(line, line[1:]): L.append(L[-1]+math.dist(p, q))
    A, B = [], []
    for i, p in enumerate(line):
        a, b = line[max(0, i-2)], line[min(len(line)-1, i+2)]; d = math.dist(a, b) or 1
        n = ((b[1]-a[1])/d, -(b[0]-a[0])/d); w = width(stops, L[i]/L[-1])
        A.append((p[0]+n[0]*w[0], p[1]+n[1]*w[0])); B.append((p[0]-n[0]*w[1], p[1]-n[1]*w[1]))
    return A, B
def cap(p, q, k=.55):
    """Rounded end from p to q, bulging to the right of the travel direction."""
    m = lerp(p, q, .5); r = math.dist(p, q)/2; a = math.atan2(p[1]-m[1], p[0]-m[0]); s = []
    for i in range(1, 8):
        t = math.pi*i/8; c, d = math.cos(t)*r, math.sin(t)*r*k; s.append((m[0]+math.cos(a)*c-math.sin(a)*d, m[1]+math.sin(a)*c+math.cos(a)*d))
    return s
def tube(js, ws, r=.5, k0=1, k1=.3):
    """ws = half widths at evenly spaced stops."""
    st = [(i/(len(ws)-1), (w, w)) for i, w in enumerate(ws)]; A, B = ribbon(bend(js, r), st)
    return soft(A + cap(A[-1], B[-1], k1) + B[::-1] + cap(B[0], A[0], k0)), A, B

# ---------- cast ----------
CAST = {
 "lan":  dict(skin="#F2C9A8", top="#5E8B78", in_="#F4EEDD", leg="#4B5876", shoe="#B65C43", hair="#D9DCDC", style="curl",  cloth="cardi", b=1.03, glasses="round", eye="smile"),
 "guo":  dict(skin="#E9B893", top="#4F7698", in_="#F4EEDD", leg="#A58E6C", shoe="#5D4A40", hair="#ECEBE5", style="short", cloth="jacket", b=1.13, glasses="square", eye="open"),
 "min":  dict(skin="#F3CAA9", top="#CB664B", in_="#F4EEDD", leg="#3F5877", shoe="#EFE9DA", hair="#4A4448", style="bob",   cloth="knit", b=.97, eye="open"),
 "qiang":dict(skin="#DDA67D", top="#8A9462", in_="#F4EEDD", leg="#4A5058", shoe="#C98B4B", hair="#3F3C40", style="crop",  cloth="polo", b=1.05, eye="open"),
 "yue":  dict(skin="#EBBB93", top="#E2A650", in_="#F8F2E2", leg="#3D4F63", shoe="#4E9088", hair="#AEB4B6", style="pony",  cloth="zip", b=.94, eye="smile"),
 "song": dict(skin="#D79F78", top="#2F5583", in_="#C9DAE3", leg="#6F7A80", shoe="#C15A3C", hair="#E4E4DE", style="cap",   cloth="puffer", b=1.05, eye="open"),
 "zhen": dict(skin="#F4CFB2", top="#8C6A88", in_="#E6DAE3", leg="#54566A", shoe="#6B4C62", hair="#B9BABE", style="bun",   cloth="quilt", b=1.02, eye="smile"),
 "bo":   dict(skin="#E6B48D", top="#3F7378", in_="#F4EEDD", leg="#48505A", shoe="#2E3740", hair="#F0EFE9", style="beard", cloth="tang", b=1.06, eye="smile"),
}
ORDER = ["lan", "guo", "min", "qiang", "yue", "song", "zhen", "bo"]
NAMES = {"lan": ("银卷发", "豆绿开衫"), "guo": ("白短发", "蓝衬衫外套"), "min": ("齐耳短发", "柿红毛衣"), "qiang": ("黑短发", "橄榄绿 Polo 衫"),
         "yue": ("低马尾", "杏黄运动衫"), "song": ("运动帽", "藏蓝背心"), "zhen": ("发髻", "藕紫夹背心"), "bo": ("光头白须", "黛绿对襟衫")}
DARK = "#4A3431"

def head(at, tilt, who, look=0, sc=1.0, eye=None, flip=False):
    """Three-quarter head. Crown -50, chin 45. Features are few, soft and all drawn the same way."""
    c = CAST[who]; sk, h, st = c["skin"], c["hair"], c["style"]; sd = shade(sk, .15); hd = shade(h, .20); hl = mix(h, "#FFFFFF", .35 if st not in ("bob", "crop") else .22)
    e = eye or c["eye"]; x = look
    face = "M-2,-50 C23,-50 39,-33 40,-9 C40,-2 37.500,2 38.500,8 C41,17 38,31 28,39 C22,43 16,45 9,45 C-10,45 -28,34 -34,15 C-42,8 -42,-6 -40,-14 C-37,-37 -22,-50 -2,-50Z"
    s = ""
    back = front = ""
    if st == "curl":
        puffs = [(-40,-18,19),(-44,4,16),(-36,-36,18),(-18,-53,19),(6,-58,18),(27,-48,16),(-41,20,12),(40,-32,11)]
        back = "".join(f'<circle cx="{a}" cy="{b}" r="{r}" fill="{hd if i%3==1 else h}"/>' for i,(a,b,r) in enumerate(puffs))
        front = form("M41,-20 C40,-36 28,-44 14,-40 C6,-34 -4,-34 -12,-28 C-20,-26 -24,-16 -31,-8 C-34,0 -38,6 -42,6 C-52,-8 -48,-40 -26,-52 C-4,-64 30,-60 40,-40 C46,-32 45,-24 41,-20Z", h, 4, -3,
                     "".join(ln(f"M{a},{b} q{r},{-r} {r*1.7:.0f},{r*.3:.0f}", hd if i%2 else hl, 2.6, .75) for i,(a,b,r) in enumerate([(-40,-14,8),(-34,-32,9),(-18,-46,9),(2,-52,9),(20,-46,8),(-24,-20,7),(-6,-38,8),(14,-42,7)])))
    elif st == "short":
        front = form("M40,-14 C41,-20 40,-26 37,-30 C30,-24 14,-26 4,-30 C-6,-26 -20,-24 -27,-14 C-29,-6 -30,2 -33,6 C-38,2 -44,-2 -44,-12 C-46,-40 -26,-58 0,-58 C26,-59 45,-40 40,-14Z", h, 4, -3,
                     ln("M4,-31 C-8,-34 -24,-32 -33,-20", hd, 2.4, .7)+ln("M10,-52 C-10,-54 -28,-46 -36,-28", hl, 2.6, .9)+ln("M12,-33 C20,-38 28,-40 34,-37", hd, 2.2, .6))
    elif st == "bob":
        back = fill("M-46,-10 C-50,14 -48,32 -36,40 C-18,46 12,44 30,38 C44,34 46,8 43,-14Z", hd)
        front = form("M42,-8 C36,-16 24,-24 14,-34 C6,-22 -14,-14 -26,-10 C-26,8 -26,26 -28,40 C-42,40 -50,26 -49,2 C-52,-36 -30,-60 0,-60 C30,-60 47,-38 45,-12 C48,8 47,28 36,37 C33,38 32,35 33,32 C38,20 42,6 42,-8Z", h, 4, -3,
                     ln("M13,-36 C-2,-26 -22,-22 -34,-8", "#8E8789", 2.6, .95)+ln("M12,-42 C-10,-38 -30,-28 -38,-6", "#8E8789", 2.2, .7)+ln("M-38,4 C-40,16 -38,28 -34,36", "#7A7376", 2.2, .7)+ln("M18,-38 C26,-30 34,-24 41,-18", "#8E8789", 2, .7))
    elif st == "crop":
        front = form("M39,-12 C40,-20 38,-26 34,-30 C24,-28 6,-30 -8,-32 C-20,-28 -26,-20 -27,-12 L-31,4 C-38,2 -43,-4 -43,-14 C-44,-42 -24,-58 0,-58 C26,-58 44,-40 39,-12Z", h, 4, -3, ln("M-4,-50 C-18,-50 -30,-40 -35,-26", hl, 2.4, .7))
        front += fill("M-30,-18 C-27,-12 -29,-2 -31,5 C-36,4 -42,0 -43,-10 C-40,-17 -35,-20 -30,-18Z", "#8E8B8C")
    elif st == "pony":
        back = form("M-34,4 C-54,6 -66,26 -62,50 C-60,62 -52,68 -46,62 C-48,44 -40,30 -26,24Z", h, 4, -2, ln("M-38,14 C-50,24 -55,40 -52,56", hd, 2.4, .6))
        front = form("M40,-12 C40,-26 30,-34 16,-38 C2,-34 -16,-26 -24,-12 C-28,-2 -32,8 -40,12 C-48,-2 -48,-34 -28,-50 C-6,-64 30,-60 40,-36 C43,-28 43,-20 40,-12Z", h, 4, -3,
                     ln("M14,-39 C-6,-36 -26,-22 -36,4", hd, 2.4, .6)+ln("M10,-50 C-12,-48 -32,-34 -40,-8", hl, 2.6, .8)+ln("M20,-38 C28,-36 35,-30 38,-22", hd, 2, .5))
        front += form("M41,-26 C30,-40 -20,-44 -44,-16 L-46,-6 C-24,-32 26,-30 42,-14Z", "#4E9088", 3, -2) + fill("M-40,4 q-8,2 -8,10 q8,4 13,-3Z", "#4E9088")
    elif st == "cap":
        back = fill("M-42,-10 C-44,6 -40,18 -32,22 L-24,-8Z", h)
        front = form("M-32,-14 C-28,-8 -29,4 -32,12 C-38,8 -43,0 -42,-14Z", h, 2, -1) + form("M42,-22 C42,-48 24,-62 -2,-62 C-30,-62 -46,-44 -45,-20 C-20,-28 18,-30 42,-22Z", "#2F5583", 5, -3, ln("M2,-61 C8,-50 10,-38 9,-27", shade("#2F5583", .3), 2, .7)+ln("M-14,-60 C-20,-48 -22,-36 -21,-25", shade("#2F5583", .3), 2, .7))
        front += form("M-10,-27 C14,-32 40,-28 58,-17 C62,-13 58,-9 52,-10 C34,-17 12,-20 -8,-18Z", "#274B75", 0, -3)
    elif st == "bun":
        back = f'<circle cx="-22" cy="-61" r="17" fill="{hd}"/><circle cx="-20" cy="-62" r="15" fill="{h}"/>' + ln("M-32,-62 C-28,-72 -14,-74 -9,-66 M-28,-56 C-22,-64 -14,-64 -11,-58", hd, 2.2, .7) + ln("M-42,-72 L2,-54", "#BC452A", 3.6)
        front = form("M40,-10 C39,-24 30,-34 15,-37 C0,-33 -16,-26 -25,-12 C-28,-2 -31,8 -36,12 C-46,2 -48,-32 -28,-48 C-6,-62 30,-58 40,-34 C43,-26 43,-18 40,-10Z", h, 4, -3,
                     ln("M13,-38 C-4,-36 -22,-26 -33,-6", hd, 2.4, .6)+ln("M8,-48 C-10,-46 -28,-36 -37,-16", hl, 2.6, .9)+ln("M19,-37 C27,-35 34,-29 38,-20", hd, 2, .5))
    elif st == "beard":
        front = form("M-33,-16 C-28,-10 -28,2 -30,12 C-38,12 -45,2 -43,-14 C-42,-20 -37,-22 -33,-16Z", h, 2, -1)
        front += form("M-32,8 C-26,16 -18,20 -8,20 C0,17 6,18 12,20 C18,17 26,18 32,19 C36,18 39,14 40,10 C42,30 34,56 12,58 C-12,58 -32,36 -32,8Z", h, 4, -3, ln("M-14,34 C-8,42 -2,48 4,52 M22,40 C20,46 16,50 12,54", hd, 2.2, .55))
        front += ln("M-20,-40 C-12,-46 -2,-47 6,-46", "#FFF4E4", 4, .55)
    # warmth, not a painted circle: a wide low-contrast wash
    warm = mix(sk, "#E07A5F", .42)
    ch = f'<ellipse cx="{-13+x}" cy="17" rx="10" ry="6.500" fill="{warm}" opacity=".42" filter="url(#sft)"/><ellipse cx="{31+x*.6}" cy="17" rx="7" ry="6" fill="{warm}" opacity=".42" filter="url(#sft)"/>'
    ex = [(-3+x, 2), (23+x, 2)]; br = mix(h, DARK, .45) if st in ("bob", "crop") else mix(h, "#7B6A66", .42)
    if c.get("glasses"): ex = [(-4+x, 3), (23+x, 3)]
    ey = ""
    for j, (a, b) in enumerate(ex):
        w = 6 if j == 0 else 5.2
        if e == "smile": ey += ln(f"M{a-w},{b+1.6} Q{a},{b-4.6} {a+w},{b+1.4}", DARK, 3)
        else: ey += ln(f"M{a-w},{b+.6} Q{a},{b-6} {a+w},{b+.6}", DARK, 2.3) + f'<ellipse cx="{a+.4}" cy="{b+.9}" rx="3.100" ry="3.500" fill="{DARK}"/><circle cx="{a+1.5}" cy="{b-.3}" r="1" fill="#fff"/>'
        ey += ln(f"M{a-w-1},{b-12.500+(1 if j==0 else 0)} Q{a},{b-16.500} {a+w+1},{b-12.500+(0 if j==0 else 1.5)}", br, 3.2, .85)
    ey += ln(f"M{-12.500+x},5 q-2.500,1 -4,3", sd, 1.9, .9) if st not in ("bob", "crop") else ""
    nose = ln(f"M{14+x},8 C{18+x},12 {19+x},17 {13+x},18", shade(sk, .27), 2.5)
    mouth = ln(f"M{2.500+x},27 Q{11+x},33.500 {20+x},26.500", "#A1503F", 2.7)
    if st == "beard": mouth = ln(f"M{5+x},26 Q{12+x},31 {19+x},25.500", "#A1503F", 2.7)
    ear = form("M-33,-5 C-42,-9 -47,0 -44,9 C-42,17 -34,20 -31,14Z", sk, 2, -1, ln("M-40,1 C-37,3 -37,8 -39,10", sd, 2))
    if st == "bob": ear = ""
    gl = ""
    if c.get("glasses") == "round": gl = "".join(f'<circle cx="{a}" cy="{b}" r="{r}" fill="#fff" fill-opacity=".16" stroke="#7A5A3A" stroke-width="2.200"/>' for a, b, r in [(-4+x,3,11.5),(23+x,3,10.5)]) + ln(f"M{7.500+x},1 Q{10+x},-1 {12.500+x},1 M{-15.500+x},2 L-36,-1", "#7A5A3A", 2.2)
    if c.get("glasses") == "square": gl = "".join(f'<rect x="{a}" y="-6" width="{w}" height="18" rx="6.500" fill="#fff" fill-opacity=".16" stroke="#4C4A4E" stroke-width="2.300"/>' for a, w in [(-15.500+x,22.500),(12+x,21)]) + ln(f"M{7+x},1 L{12+x},1 M{-15.500+x},1 L-36,-1", "#4C4A4E", 2.3)
    if st == "beard": inner = front + mouth
    else: inner = mouth + front
    g = back + form(face, sk, 5, -2, ch, .12) + nose + ey + ear + inner + gl
    return f'<g transform="translate({at[0]:.1f} {at[1]:.1f}) rotate({tilt:.1f}) scale({-sc if flip else sc} {sc})">{g}</g>'

def hand(w, ang, sk, kind="rest", m=1, sc=1.0):
    """Soft mitten with a thumb. ang: direction of the fingers in P() degrees. m=-1 puts the thumb on the other side."""
    sd = shade(sk, .22)
    if kind == "fist": g = form("M-7,-8 C0,-13 14,-13 20,-7 C25,-1 24,8 18,11 C10,14 0,12 -7,8Z", sk, 2, -2, ln("M10,-8 C15,-4 15,4 11,9", sd, 1.8, .7))
    elif kind == "flat": g = form("M-7,-7 C4,-9 18,-9 30,-6 C37,-4 38,3 31,5 C18,8 4,8 -7,7Z", sk, 0, -2) + form("M2,-5 C8,-14 17,-17 20,-13 C20,-8 14,-4 9,-1Z", sk, 0, -1)
    else: g = form("M-7,-8 C4,-10 15,-10 24,-6 C31,-2 32,6 25,9 C15,12 3,11 -7,8Z", sk, 2, -2, ln("M15,3 L27,3", sd, 1.8, .6)) + form("M1,-6 C7,-13 15,-15 18,-11 C18,-6 12,-2 6,0Z", sk, 1, -1)
    return f'<g transform="translate({w[0]:.1f} {w[1]:.1f}) rotate({ang-90:.1f}) scale({sc} {sc*m})">{g}</g>'

def shoe(a, c, ang=0, L=1.0, far=False):
    if ang == "toe":
        c = shade(c, .16) if far else c
        d = "M-19,-12 C-26,-2 -34,8 -33,18 C-16,24 4,34 18,47 L54,47 C60,38 50,29 37,27 C29,18 22,-2 18,-14 C8,-9 -8,-8 -19,-12Z"
        return f'<g transform="translate({a[0]:.1f} {a[1]:.1f})">{form(d, c, 3, -4, ln("M20,6 L27,-1 M28,17 L35,10", mix(c, "#FFFFFF", .55), 2.6))}<path d="M-34,15 C-16,22 4,31 19,43 H57 C59,48 57,51 53,51 H15 C-2,38 -18,29 -33,24Z" fill="{"#F2ECDD" if not far else "#D2CDC6"}"/></g>'
    """Rounded walking shoe; L < 1 foreshortens it for feet turned toward the viewer."""
    c = shade(c, .16) if far else c; so = "#F2ECDD" if not far else "#D2CDC6"
    if hx(c)[0] > 215 and hx(c)[2] > 200: so = "#CFC8B8" if not far else "#B9B3A8"
    g = form("M-19,-12 C-24,4 -27,16 -25,24 L58,24 C63,12 52,4 39,1 C28,-2 23,-8 18,-14 C8,-9 -8,-8 -19,-12Z", c, 3, -4, ln("M20,-3 L28,-8 M28,1 L36,-4", mix(c, "#FFFFFF", .55), 2.6))
    g += fill("M-27,22 C0,25 34,25 60,22 C63,27 61,32 55,32 H-22 C-28,32 -29,27 -27,22Z", so)
    return f'<g transform="translate({a[0]:.1f} {a[1]:.1f}) rotate({ang:.1f}) scale({L} 1)">{g}</g>'

class Torso:
    """Curved spine with left/right widths; tp(t, u) maps garment details onto it."""
    def __init__(s, hip, neck, bow, view, b, belly=0):
        ext = 24 if view == "q" else 15
        u = P((0, 0), math.degrees(math.atan2(neck[0]-hip[0], hip[1]-neck[1])), 1); base = (hip[0]-u[0]*ext, hip[1]-u[1]*ext)
        m = lerp(base, neck, .5); L = math.dist(base, neck); nx, ny = (neck[1]-base[1])/L, -(neck[0]-base[0])/L; ctl = (m[0]+nx*bow*2, m[1]+ny*bow*2)
        s.line = [((1-t)**2*base[0]+2*t*(1-t)*ctl[0]+t*t*neck[0], (1-t)**2*base[1]+2*t*(1-t)*ctl[1]+t*t*neck[1]) for t in [i/40 for i in range(41)]]
        q = view == "q"
        st = ([(0,(47,48)),(.28,(43,46+belly)),(.58,(44,45+belly*.5)),(.76,(45,44)),(.90,(35,34)),(1,(16,16))] if q else [(0,(41,40)),(.28,(37,41+belly)),(.58,(40,38+belly*.4)),(.80,(36,31)),(.93,(25,20)),(1,(15,13))])
        s.st = [(t, (l*b, r*b)) for t, (l, r) in st]; s.A, s.B = ribbon(s.line, s.st)
        n = (u[0]*-9, u[1]*-9); mid = lerp(s.A[0], s.B[0], .5); hem = [(s.B[0][0]*(1-t)**2+2*(mid[0]+n[0]*1.6)*t*(1-t)+s.A[0][0]*t*t, s.B[0][1]*(1-t)**2+2*(mid[1]+n[1]*1.6)*t*(1-t)+s.A[0][1]*t*t) for t in [i/8 for i in range(1, 8)]]
        s.d = soft(s.A[::3] + s.B[::-3] + hem[1::2], 1)
    def tp(s, t, u):
        f = t*40; i = min(39, int(f)); a = lerp(s.A[i], s.A[i+1], f-i); b = lerp(s.B[i], s.B[i+1], f-i); return lerp(a, b, (u+1)/2)
    def ln(s, u0, u1, t0=0, t1=1, bow=0, n=12):
        return smooth([s.tp(t0+(t1-t0)*k/n, u0+(u1-u0)*k/n+bow*math.sin(math.pi*k/n)) for k in range(n+1)])
    def across(s, t, u0=-1.05, u1=1.05, sag=.03, n=8): return smooth([s.tp(max(0, min(1, t-sag*math.sin(math.pi*k/n))), u0+(u1-u0)*k/n) for k in range(n+1)])
    def band(s, ua, ub, t0=0, t1=1, n=14):
        """Strip between two u-functions."""
        T = [t0+(t1-t0)*k/n for k in range(n+1)]; return pth([s.tp(t, ua(t)) for t in T] + [s.tp(t, ub(t)) for t in T[::-1]])

def garment(T, c, q):
    t, inn = c["top"], c["in_"]; d = shade(t, .24); hi = mix(t, "#FFFFFF", .28); k = c["cloth"]; f = .16 if q else .55; x = ""
    if k in ("cardi", "jacket"):
        a = lambda z: f-.17+.10*(1-z); b = lambda z: f+.42-.10*z if q else 1.2
        x += fill(T.band(a, b, 0, 1), inn) + ln(T.ln(a(0), a(1)), d, 3.2) + (ln(T.ln(b(0), b(1)), d, 3.2) if q else "")
        x += ln(T.across(.30, a(.3), b(.3)), shade(inn, .16), 2, .8)
        if k == "cardi":
            x += "".join(f'<circle cx="{p[0]:.1f}" cy="{p[1]:.1f}" r="3.400" fill="#E9DDBE"/>' for p in [T.tp(z, a(z)-.09) for z in (.14,.34,.54)])
            x += ln(T.across(.07, -1.05, a(.07)), d, 2.2, .7) + "".join(ln(T.ln(u, u, 0, .06, n=2), d, 1.8, .6) for u in [-.95+.12*i for i in range(9) if -.95+.12*i < a(0)-.03])
        else:
            x += ln(T.across(.62, -.62, -.12, .0), d, 2.6) + ln(T.ln(-.62, -.62, .47, .62, n=2), d, 2.2, .8) + ln(T.ln(-.12, -.12, .47, .62, n=2), d, 2.2, .8) + ln(T.across(.47, -.62, -.12, .02), d, 2.2, .8)
    if k == "knit":
        x += "".join(ln(T.ln(u, u, 0, .075, n=2), d, 2, .65) for u in [-1+.1*i for i in range(21)]) + ln(T.across(.08), d, 2.4, .7)
        r = random.Random(4)
        for j in range(5):
            for i in range(7):
                p = T.tp(.20+j*.12, -.82+i*.27+(j%2)*.13); x += ln(f"M{p[0]-4:.1f},{p[1]-3:.1f} l4,5 l4,-5", hi, 2, .55)
    if k == "polo":
        x += ln(T.ln(f+.04, f+.02, .60, 1), d, 2.4) + "".join(f'<circle cx="{p[0]:.1f}" cy="{p[1]:.1f}" r="2.600" fill="#F4EEDD"/>' for p in [T.tp(z, f+.12) for z in (.70,.82)]) + ln(T.across(.05), d, 2.2, .6)
    if k == "zip":
        x += ln(T.ln(f+.08, f+.02, .55, 1), "#FBF6E8", 4) + ln(T.across(.64, sag=.05), "#FBF6E8", 6, .95) + ln(T.across(.06), d, 2.4, .6)
    if k == "puffer":
        x += "".join(ln(T.across(z, sag=.035), d, 2.8, .75) + ln(T.across(z-.03, sag=.035), hi, 2.4, .35) for z in (.16,.33,.50,.67,.82)) + ln(T.ln(f+.05, f+.02), "#E9E3D2", 3.2)
    if k == "quilt":
        x += "".join(ln(T.ln(u, u+.9, 0, 1, n=8), d, 1.8, .55) + ln(T.ln(u+.9, u, 0, 1, n=8), d, 1.8, .55) for u in [-1.9+.36*i for i in range(9)]) + ln(T.ln(f, f), shade(t, .34), 4) + "".join(f'<circle cx="{p[0]:.1f}" cy="{p[1]:.1f}" r="3.800" fill="#E8C98A"/>' for p in [T.tp(z, f) for z in (.18,.40,.62,.82)])
    if k == "tang":
        x += ln(T.ln(f, f), d, 2.6)
        for z in (.20,.40,.60,.80):
            p, r_ = T.tp(z, f-.17), T.tp(z, f+.17); x += ln(f"M{p[0]:.1f},{p[1]:.1f} L{r_[0]:.1f},{r_[1]:.1f}", "#E9DDBE", 3.6) + f'<circle cx="{lerp(p,r_,.5)[0]:.1f}" cy="{lerp(p,r_,.5)[1]:.1f}" r="3.600" fill="#E9DDBE"/>'
    x += ln(T.across(.34, -.9, -.35, .03), d, 2.2, .45) + ln(T.across(.26, .5, .95, .03), d, 2.2, .4)
    return form(T.d, t, 7, -2, x, .16)

def figure(who, hip, neck, legs, arms, tilt=0, view="q", bow=5, look=0, belly=None, props="", over="", sc_head=1.0, eye=None, flip=False, hd=None):
    """legs = [(far knee|None, ankle, foot angle, foot length), near ...]; arms = [(shoulder du, elbow side, wrist, hand angle, kind, thumb, layer)].
    layer: 'back' behind the torso, 'front' over it. props go between torso and front arms, over goes last."""
    c = CAST[who]; b, sk, q = c["b"], c["skin"], view == "q"; belly = {"guo": 9, "bo": 6, "qiang": 3, "song": 4}.get(who, 0) if belly is None else belly
    T = Torso(hip, neck, bow, view, b, belly); k = c["cloth"]
    slv = c["in_"] if k in ("puffer", "quilt") else c["top"]
    def leg(i):
        (du, side, a, ang, L) = legs[i]; far = i == 0; col = shade(c["leg"], .17) if far else c["leg"]; h = (hip[0]+du, hip[1]); l = math.dist(h, a); s_ = l/(THIGH+SHANK)*(1.0012 if i else (1.011 if q else 1.004)) if l > (.95 if q else .975)*(THIGH+SHANK) else 1
        kn = ik(h, a, THIGH*s_, SHANK*s_, side); w = 1 if q else 1.04; rr = .34 if l < .85*(THIGH+SHANK) else .55
        d, A, B = tube([h, kn, lerp(kn, a, .95)], [37*b*w, 36*b*w, 32*w, 28, 26, 25, 24.5], rr, 1, .16)
        dk = shade(col, .22); m = len(A)
        x = ln(smooth([lerp(A[int(m*z)], B[int(m*z)], u) for z, u in ((.62,.55),(.78,.5),(.93,.52))]), dk, 2, .4) + ln(smooth([lerp(A[-5], B[-5], u) for u in (-.05,.5,1.05)]), dk, 2.4, .6)
        ben = abs(math.degrees(math.atan2(kn[1]-h[1], kn[0]-h[0])-math.atan2(a[1]-kn[1], a[0]-kn[0])))
        if ben > 45: x += ln(smooth([lerp(A[int(m*.5)], B[int(m*.5)], u) for u in (-.02,.22,.4)]), dk, 2.6, .6)
        sock = tube([lerp(kn, a, .86), a], [13, 14], .5, .3, .3)[0]
        return fill(sock, "#E9E2D2" if not far else "#C9C3BA") + shoe(a, c["shoe"], ang, L, far) + form(d, col, 5, -1, x, .15)
    S = lambda du: T.tp(.815, du*.80 if q else du)
    top_ = c["top"]
    def arm(spec):
        du, side, w, ha, kind, th, layer = spec; s0 = S(du); far = layer == "back"; col = shade(slv, .15) if far else slv; skn = shade(sk, .13) if far else sk
        l = math.dist(s0, w); z = min(1.0, max(.76, l/(UARM+FARM-3))) if q else (l/(UARM+FARM)*1.008 if l > .92*(UARM+FARM) else 1.0); u, f_ = UARM*z, FARM*z
        if l > u+f_-1: u, f_ = u*(l+1)/(u+f_), f_*(l+1)/(u+f_)
        pf = side if isinstance(side, tuple) else ((-1, .8) if du < 0 else (1, .8)) if q else (-1, .7)
        e = max((ik(s0, w, u, f_, v) for v in (1, -1)), key=lambda p: p[0]*pf[0]+p[1]*pf[1])
        ang = ha if ha is not None else 90+math.degrees(math.atan2(w[1]-e[1], w[0]-e[0])); dk = shade(col, .24)
        if k == "polo":
            o = form(tube([lerp(s0, e, .5), e, w], [16, 16, 15, 13, 10.5], .5, .4, .4)[0], skn, 3, -1) + hand(w, ang, skn, kind, th)
            d, A, B = tube([s0, lerp(s0, e, .84)], [25*b, 24*b, 22.5*b, 22*b], .5, 1, .1); o += form(d, col, 5, -1, ln(smooth([lerp(A[-2], B[-2], u_) for u_ in (0,.5,1)]), "#F4EEDD", 2.6, .8), .16); return o
        o = hand(w, ang, skn, kind, th) + form(tube([lerp(e, w, .8), w], [11, 9.5], .5, .3, .6)[0], skn, 2, -1)
        d, A, B = tube([s0, e, lerp(e, w, .93)], [23.5*b, 23*b, 21, 19, 16.5, 15], .55, 1, .2); m = len(A)
        x = ln(smooth([lerp(A[-4], B[-4], u_) for u_ in (-.05,.5,1.05)]), dk, 2.2, .65)
        ax = lerp(s0, w, .5); near_ = math.dist(A[m//2], ax) < math.dist(B[m//2], ax); bx, ox = (B, A) if near_ else (A, B)
        x += ln(smooth([lerp(ox[int(m*.5)], bx[int(m*.5)], u_) for u_ in (0,.25,.42)]), dk, 2.4, .55)
        if k == "zip": x += ln(smooth([lerp(A[i], B[i], .5) for i in range(2, m-4, 6)]), "#FBF6E8", 4.5, .9)
        sdw = ""
        if not far:      # a quiet contact shadow on the body keeps the arm readable at a distance
            i = next(_n); sdw = f'<clipPath id="q{i}"><path d="{T.d}"/></clipPath><g clip-path="url(#q{i})"><path d="{d}" fill="{shade(top_, .42)}" opacity=".55" transform="translate(4 5)"/></g>'
        return sdw + o + form(d, col, 5, -1, x, .17)
    ang = math.degrees(math.atan2(neck[0]-T.line[-6][0], T.line[-6][1]-neck[1])); hb = hd if hd is not None else ang*.5+tilt
    at = P(P(neck, ang, 9), hb, 43*sc_head); at = (at[0]+(3 if q else 5), at[1])
    nk = tube([P(neck, ang, -14), P(neck, ang, 8), lerp(neck, at, .55)], [18, 17, 17.5], .5, .5, .5)[0]
    top = c["top"]; colr = ""; n0, n1 = T.tp(.985, -1.08), T.tp(.985, 1.12); m0 = T.tp(.93, .2)
    if k in ("knit", "quilt", "zip", "tang"):
        cc = c["in_"] if k == "quilt" else top; up = {"knit": 10, "quilt": 15, "zip": 13, "tang": 11}[k]
        l1, r1 = P(n0, ang, up), P(n1, ang, up-2); l2, r2 = P(n0, ang-4, -7), P(n1, ang+4, -7); b1, b2 = P(lerp(l1, r1, .55), ang, -7), P(lerp(l2, r2, .55), ang, -10)
        dd = f"M{l1[0]:.1f},{l1[1]:.1f}Q{b1[0]:.1f},{b1[1]:.1f} {r1[0]:.1f},{r1[1]:.1f}L{r2[0]:.1f},{r2[1]:.1f}Q{b2[0]:.1f},{b2[1]:.1f} {l2[0]:.1f},{l2[1]:.1f}Z"
        colr = form(dd, cc, 4, -2, "".join(ln(f"M{lerp(l1,r1,i/8)[0]:.1f},{lerp(l1,r1,i/8)[1]-4:.1f}L{lerp(l2,r2,i/8)[0]:.1f},{lerp(l2,r2,i/8)[1]+8:.1f}", shade(cc,.24), 1.8, .6) for i in range(9)) if k == "knit" else "")
    elif k in ("jacket", "polo"):
        l1, r1 = P(n0, ang, 5), P(n1, ang, 4); colr = form(pth([l1, T.tp(.97, .1), T.tp(.86, .02), T.tp(.89, -.95)]), top, 2, -2, "", .10) + form(pth([r1, T.tp(.97, .3), T.tp(.85, .44), T.tp(.89, 1.05)]), top, 2, -2, "", .14)
        colr += ln(pth([T.tp(.97, .1), T.tp(.86, .02), T.tp(.89, -.95)], False), shade(top, .28), 2, .7)
    g = "".join(arm(a) for a in arms if a[6] == "back") + leg(0) + leg(1)
    hipd = tube([(hip[0]-6, hip[1]+4), (hip[0]+6, hip[1]+4)], [38*b, 38*b], .5, 1, 1)[0]; g += fill(hipd, c["leg"])
    g += form(nk, sk, 5, 0, "", .16) + garment(T, c, q) + (ln(T.across(.97, -.9, 1, .05), shade(c["in_"], .18), 3) if k == "cardi" else "")
    g += head(at, hb, who, look, sc_head, eye, flip) if k not in ("knit", "quilt", "zip", "tang") else ""
    g += colr + (head(at, hb, who, look, sc_head, eye, flip) if k in ("knit", "quilt", "zip", "tang") else "")
    return g + props + "<!--near-->" + "".join(arm(a) for a in arms if a[6] == "front") + over

# ---------- objects ----------
def mug(x, y, s=1.0, rim=JI, body="#FBFAF4", letter="", flip=False, chip=True):
    """Enamel mug: rolled rim, open mouth, strap handle, one honest chip."""
    i = next(_n); sh = mix(body, "#6F8AA3", .30)
    g = f'<path d="M46,-62 C78,-68 82,-18 44,-20" fill="none" stroke="{rim}" stroke-width="13" stroke-linecap="round"/><path d="M46,-62 C78,-68 82,-18 44,-20" fill="none" stroke="{body}" stroke-width="7" stroke-linecap="round"/>'
    d = "M-46,-88 C-45,-58 -43,-30 -41,-9 C-40,-3 -36,0 -30,1 C-10,4 12,4 30,1 C36,0 40,-3 41,-9 C43,-30 45,-58 46,-88Z"
    g += f'<clipPath id="g{i}"><path d="{d}"/></clipPath><path d="{d}" fill="{body}"/><g clip-path="url(#g{i})"><path d="M-60,-100 H-30 C-31,-60 -29,-20 -24,10 H-60Z" fill="{sh}" opacity=".75"/><path d="M27,-80 C27,-52 25,-28 23,-12" fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round"/><path d="M-50,-7 C-20,-1 20,-1 50,-7 V10 H-50Z" fill="{rim}"/></g>'
    g += f'<ellipse cx="0" cy="-88" rx="48" ry="11" fill="{rim}"/><ellipse cx="0" cy="-88.500" rx="40" ry="6.800" fill="{mix(body,"#4A6B86",.38)}"/><path d="M-39,-87 C-20,-81 20,-81 39,-87 C30,-80 -30,-80 -39,-87Z" fill="{mix(body,"#C9A36A",.5)}"/>'
    if chip: g += f'<path d="M-33,-18 q5,-5 8,0 q1,6 -5,6 q-5,-1 -3,-6Z" fill="{rim}"/>'
    if letter: g += f'<text x="0" y="-30" text-anchor="middle" font-family="Songti SC" font-weight="900" font-size="40" fill="{rim}">{letter}</text>'
    return f'<g transform="translate({x:.1f} {y:.1f}) scale({-s if flip else s} {s})">{g}</g>'
def bell(c, s=1.0, far=False):
    a = "#D9A23F" if not far else "#B98634"; b = "#3E4A55"
    g = f'<rect x="-30" y="-5.500" width="60" height="11" rx="4" fill="{b}"/>' + "".join(form(f"M{x-10},-17 q0,-6 6,-6 h8 q6,0 6,6 v34 q0,6 -6,6 h-8 q-6,0 -6,-6Z", a, 3, -3, "", .2) for x in (-36, 36)) + "".join(form(f"M{x-5},-11 q0,-4 4,-4 h2 q4,0 4,4 v22 q0,4 -4,4 h-2 q-4,0 -4,-4Z", a, 2, -2, "", .28) for x in (-49, 49))
    return f'<g transform="translate({c[0]:.1f} {c[1]:.1f}) scale({s})">{g}</g>'
SFT = '<filter id="sft" x="-60%" y="-60%" width="220%" height="220%"><feGaussianBlur stdDeviation="2.600"/></filter><filter id="sft2" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="5"/></filter>'
def alldefs(d=1.0): return defs(d).replace("</defs>", SFT + "</defs>")
def shadow(x, w, y=FLOOR+4, o=.20): return f'<ellipse cx="{x}" cy="{y}" rx="{w}" ry="8" fill="#3B4660" opacity="{o}"/>'

# ---------- standing at ease: eight different ways ----------
def fan(p, ang):
    g = form("M0,-14 C-40,-22 -52,-66 -30,-88 C-14,-104 18,-104 32,-86 C52,-62 40,-20 0,-14Z", "#D9BE86", 4, -3, "".join(ln(f"M0,-16 Q{x*.5},-54 {x},-94", "#B2935A", 1.8, .7) for x in (-34,-22,-11,0,11,22,34)))
    return f'<g transform="translate({p[0]} {p[1]}) rotate({ang})">{ln("M0,22 L0,-24","#9C7443",7)}{g}</g>'
def towel(T1, T2): return form(f"M{T1[0]},{T1[1]} C{T1[0]+8},{T1[1]-14} {T1[0]+30},{T1[1]-14} {T1[0]+36},{T1[1]-2} L{T2[0]+16},{T2[1]} C{T2[0]},{T2[1]+7} {T2[0]-18},{T2[1]+5} {T2[0]-24},{T2[1]}Z", "#F6F1E2", 4, -2, ln(f"M{T2[0]-26},{T2[1]-14} L{T2[0]+18},{T2[1]-14} M{T2[0]-26},{T2[1]-7} L{T2[0]+18},{T2[1]-7}", "#1D3F72", 2.6))
def ease(who):
    """Weight on one leg, shoulders loose, head a little off the vertical. Every pose is different on purpose."""
    A = ANKLE
    base = dict(hip=(194, A-283), neck=(203, A-283-160), bow=-4, tilt=4,
                legs=[(17, -1, (250, A-2), 7, .84), (-15, 1, (181, A), -3, .66)])
    def L(dx, far, near): return [(17, -1, (far+8, A-2), 7, .84), (-15, 1, (near+4, A), -3, .66)]
    if who == "lan":
        base.update(tilt=-5, neck=(196, A-442), bow=3, props=mug(222, A-318, .50), arms=[(.86, -1, (243, A-331), 262, "rest", -1, "front"), (-.84, -1, (196, A-326), 88, "rest", 1, "front")])
    elif who == "guo":
        base.update(tilt=5, hip=(188, A-284), neck=(205, A-444), arms=[(.85, -1, (250, A-272), 186, "rest", 1, "back"), (-.86, -1, (158, A-262), 172, "fist", 1, "front")])
    elif who == "min":
        base.update(tilt=6, hip=(187, A-283), neck=(199, A-443), arms=[(.86, (1,1), (286, A-452), 8, "flat", -1, "back"), (-.84, 1, (156, A-250), 172, "rest", 1, "front")])
    elif who == "qiang":
        base.update(tilt=-4, neck=(195, A-444), bow=2, legs=L(0, 240, 172), arms=[(.86, -1, (252, A-266), 184, "rest", -1, "back"), (-.84, 1, (162, A-250), 174, "rest", 1, "front")])
    elif who == "yue":
        base.update(tilt=5, hip=(186, A-283), neck=(203, A-443), arms=[(.86, -1, (246, A-288), 236, "rest", 1, "front"), (-.86, 1, (160, A-252), 176, "fist", 1, "front")])
        base["over"] = ""
    elif who == "song":
        base.update(tilt=4, hip=(198, A-283), neck=(200, A-443), bow=5, legs=L(0, 236, 180), arms=[(.82, -1, (228, A-300), 250, "rest", 1, "back"), (-.84, 1, (170, A-292), 110, "rest", 1, "back")])
    elif who == "zhen":
        base.update(tilt=-6, neck=(196, A-442), bow=3, legs=L(0, 238, 176), arms=[(.86, -1, (226, A-292), 246, "rest", -1, "front"), (-.84, -1, (196, A-287), 112, "rest", 1, "front")])
    else:
        base.update(tilt=5, hip=(192, A-283), neck=(201, A-443), props=fan((238, A-356), 14), arms=[(.86, -1, (250, A-270), 186, "rest", 1, "back"), (-.84, -1, (222, A-346), 62, "fist", 1, "front")])
    k = {x: base[x] for x in ("hip", "neck", "legs", "arms", "tilt", "bow")}
    extra = ""
    if who == "qiang": base["over"] = towel((143, A-424), (160, A-318))
    return shadow(208, 78) + figure(who, k["hip"], k["neck"], k["legs"], k["arms"], k["tilt"], "q", k["bow"], props=base.get("props", "") + extra, over=base.get("over", ""))

def sitting(who="min", x=250, cup=True, eye=None):
    """Leaning into the chair back, ankles loose, both hands round a warm mug."""
    hip = (x, FLOOR-172-34); neck = (x+2, hip[1]-160)
    w = (x+66, hip[1]-62)
    return figure(who, hip, neck, [(12, -1, (x+156, ANKLE), 0, .95), (-2, -1, (x+112, ANKLE), 0, .95)],
                  [(.62, (.1, 1), (w[0]+30, w[1]-2), 268, "rest", -1, "back"), (-.50, -1, (w[0]-10, w[1]+4), 78, "rest", 1, "front")], -3, "q", -6, props=mug(w[0]+8, w[1]+18, .52) if cup else "", eye=eye)

# ---------- exercises: strict side view for the body, head turned to the viewer ----------
def ex(who, hip, lean, ankN, ankF, wN, wF, hN=("fist", 180, 1), hF=("fist", 180, 1), bow=-3, angN=0, angF=0, props="", over="", sN=-1, sF=-1, knee=-1, hd=None, backarm=True):
    neck = P(hip, lean, 170)
    return figure(who, hip, neck, [(8, knee, ankF, angF, 1), (-2, knee, ankN, angN, 1)],
                  [(.02, sF, wF, hF[1], hF[0], hF[2], "back"), (-.12, sN, wN, hN[1], hN[0], hN[2], "front")], 0, "s", bow, props=props, over=over, hd=hd)
def chairstand(up, who="min", x=285):
    if not up:
        hip = (x, FLOOR-172-32); return ex(who, hip, 14, (x+96, ANKLE), (x+116, ANKLE), (x+84, hip[1]-37), (x+100, hip[1]-35), ("rest", 106, 1), ("rest", 106, 1), hd=6)
    hip = (x+94, ANKLE-284); return ex(who, hip, 1, (x+96, ANKLE), (x+116, ANKLE), (x+98, hip[1]+28), (x+114, hip[1]+26), ("rest", 176, 1), ("rest", 172, 1), hd=2)
PW = 640
def push(near, who="min"):
    a = (350, ANKLE); th = 19 if near else 9; hip = P(a, th, 286)
    return ex(who, hip, th, a, (372, ANKLE), (PW-14, 296), (PW-13, 280), ("flat", 4, -1), ("flat", 4, -1), bow=0, sN=-1, sF=-1, hd=th*.45)
def row(pull, who="yue"):
    hip = (285, ANKLE-262); sh = P(hip, 46, 138); w = (sh[0]-44, sh[1]+92) if pull else (sh[0]+4, sh[1]+196)
    return ex(who, hip, 46, (296, ANKLE), (346, ANKLE), w, (556, 418), ("fist", 180, 1), ("rest", 96, 1), bow=2, hd=20, sN=(-1, -.9) if pull else -1), P(w, 180, 8)
def hinge(down, who="bo"):
    hip, lean, h = ((322, ANKLE-268), 40, 18) if down else ((392, ANKLE-284), 1, 2); sh = P(hip, lean, 138); w = (sh[0]+2, sh[1]+196) if down else (sh[0]+20, sh[1]+194)
    return ex(who, hip, lean, (392, ANKLE), (408, ANKLE), w, (w[0]+20, w[1]-4), bow=2 if down else -3, hd=h), P(w, 180, 8)
def heel(up, who="zhen"):
    r = 19 if up else 0; ank = (300, ANKLE-r); hip = (304 if up else 298, ank[1]-284)
    return ex(who, hip, 2, ank, (322, ANKLE-r), (hip[0]+126, 426), (hip[0]+140, 422), ("rest", 100, 1), ("rest", 100, 1), hd=2, angN="toe" if up else 0, angF="toe" if up else 0)
def carry(on, who="guo"):
    hip = (300, ANKLE-284); w = (hip[0]+12, hip[1]+40)
    return ex(who, hip, 1, (296, ANKLE), (318, ANKLE), w, (432, 424), ("fist" if on else "rest", 178, 1), ("rest", 98, 1), hd=2), P(w, 180, 8)
def march(who="min", x=270):
    """Warm-up step on the spot: one knee up, arms swinging low."""
    hip = (x, ANKLE-283); return ex(who, hip, 2, (x-2, ANKLE), (x+74, ANKLE-96), (x+74, hip[1]-52), (x-56, hip[1]+10), ("fist", 60, 1), ("fist", 205, 1), hd=0, angF=6, sF=-1)
def scene_ex(k, eff, who):
    """Exercise picture without floor or labels. Returns svg body."""
    if k == 0: return chair(210) + chairstand(eff, who)
    if k == 1: return push(eff, who)
    if k == 2: b, g = row(eff, who); return table(498, 430, 190) + b_with(b, g)
    if k == 3: b, g = hinge(eff, who); return bell((g[0]+20, g[1]-4), .82, True) + b_with(b, g)
    if k == 4: return table(384, 436, 210) + heel(eff, who)
    b, g = carry(eff, who); return table(410, 436, 190) + (b_with(b, g) if eff else bell((520, 414), .8) + b)
def b_with(b, g):
    """Dumbbell sits inside the near fist: draw it just before the last arm (hand and sleeve)."""
    return b.replace("<!--near-->", bell(g, .86)) if "<!--near-->" in b else b + bell(g, .86)
