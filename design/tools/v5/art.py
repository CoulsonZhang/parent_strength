"""Round 5 illustrations. Same skeleton as round 4 (joint maths in ../gen_images.py), redrawn bodies,
eight selectable characters. A character changes hair, clothes and build, never the joints."""
import math, os, sys, itertools
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from gen_images import P, ik, cone, TORSO, ANKLE, FLOOR, THIGH, SHANK, UARM, FARM

COBALT, INK, BLUE = "#163A7D", "#16213A", "#1F5FB8"
SKY, WALL, GROUND = "#DBE9F6", "#C3D9EE", "#A7C2DF"
SUN, SUN_D, LEAF, LEAF_D = "#F2B233", "#C98A12", "#23704F", "#185239"
WOOD, WOOD_D = "#C88D55", "#9C683A"
_id = itertools.count()

# skin, skin shade, top, top shade, trousers, trousers shade, shoe, hair, hair shade, build
CAST = {
 "lan":  dict(n="卷发，绿开衫", role="奶奶辈", skin=("#F0C19D","#D9A078"), top=("#2A7A58","#1B5A3F"), leg=("#3A4663","#2A344C"), shoe="#B9482F", hair=("#C3CAD3","#99A4B1"), style="curl", glasses=1, cloth="cardigan", b=1.0, sleeve="long", old=1),
 "guo":  dict(n="白短发，蓝 Polo 衫", role="爷爷辈", skin=("#E6B08A","#CC9068"), top=("#2C78C4","#1D5A99"), leg=("#8B7355","#6E5A41"), shoe="#3A4663", hair=("#DDE1E6","#AEB7C2"), style="short", glasses=1, cloth="polo", b=1.1, sleeve="short", old=1),
 "min":  dict(n="齐耳短发，玫红上衣", role="中年女性", skin=("#F2C6A4","#DBA47D"), top=("#C5496B","#9C3350"), leg=("#33507F","#243B62"), shoe="#E9EDF2", hair=("#4A4450","#8F8A96"), style="bob", glasses=0, cloth="crew", b=.96, sleeve="mid", old=0),
 "qiang":dict(n="黑短发，橄榄绿衫", role="中年男性", skin=("#D9A077","#BC8159"), top=("#75823F","#59642D"), leg=("#3D4454","#2C323F"), shoe="#C9763A", hair=("#2F2F38","#8B8F98"), style="crop", glasses=0, cloth="henley", b=1.06, sleeve="short", old=0),
 "yue":  dict(n="马尾发带，橙色运动衣", role="爱运动的长辈", skin=("#E3AC84","#C98C62"), top=("#DD6B33","#B34F1E"), leg=("#28324A","#1B2336"), shoe="#2A9D8F", hair=("#A9B1BD","#828D9B"), style="pony", glasses=0, cloth="track", b=.93, sleeve="long", old=1),
 "song": dict(n="运动帽，短裤", role="爱运动的长辈", skin=("#CF9468","#B0774D"), top=("#C6D8EA","#9FB9D3"), leg=("#2B4F94","#1F3B70"), shoe="#D9542B", hair=("#E3E6EA","#B3BBC5"), style="cap", glasses=0, cloth="raglan", b=.98, sleeve="short", shorts=1, old=1),
 "zhen": dict(n="发髻，紫背心", role="奶奶辈", skin=("#F2CBAE","#DAA884"), top=("#7A4C8C","#5C3569"), leg=("#4B5566","#384050"), shoe="#5C3569", hair=("#8F98A5","#6D7784"), style="bun", glasses=0, cloth="vest", b=1.04, sleeve="long", old=1),
 "bo":   dict(n="光头白胡子，盘扣衫", role="爷爷辈", skin=("#E8B690","#CE966D"), top=("#2F6B78","#214F59"), leg=("#2F6B78","#214F59"), shoe="#2B2F3A", hair=("#EEF0F2","#B9C1CA"), style="bald", glasses=1, cloth="tang", b=1.0, sleeve="long", old=1),
}
ORDER = list(CAST)
SLEEVE = {"zhen": ("#D9C6E2","#B79DC4"), "song": ("#2C5CA8","#1F447F")}   # vest and raglan sleeves differ from the body

def shp(d, fill, edge=None, w=0, extra=""):
    d = " ".join(d) if isinstance(d, list) else d
    s = f' stroke="{edge}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"' if edge else ""
    return f'<path d="{d}" fill="{fill}"{s} {extra}/>'
def ln(d, c, w): return shp(d, "none", c, w)

def tube(p, q, r1, r2):
    """Tapered limb: round at p, cut flat at q (a cuff or hem). Returns (path, [side lines], cuff line)."""
    dx, dy = q[0]-p[0], q[1]-p[1]; d = math.hypot(dx, dy) or 1; n = (-dy/d, dx/d)
    pt = lambda c, r, s: (c[0]+n[0]*r*s, c[1]+n[1]*r*s)
    a, b, c, e = pt(p,r1,1), pt(q,r2,1), pt(q,r2,-1), pt(p,r1,-1)
    mid = lambda u, v, t: (u[0]+(v[0]-u[0])*t, u[1]+(v[1]-u[1])*t)
    f = lambda z: f"{z[0]:.1f},{z[1]:.1f}"
    bulge = (q[0]+dx/d*5, q[1]+dy/d*5)
    body = (f"M{f(a)}L{f(b)}Q{f(bulge)} {f(c)}L{f(e)}Z", f"M{p[0]-r1:.1f},{p[1]:.1f}a{r1},{r1} 0 1 0 {2*r1},0a{r1},{r1} 0 1 0 {-2*r1},0Z")
    m1, m2 = mid(a,b,.38), mid(e,c,.38)
    return list(body), [f"M{f(m1)}L{f(b)}", f"M{f(m2)}L{f(c)}"], f"M{f(b)}Q{f(bulge)} {f(c)}"

def head(neck, ang, who):
    c = CAST[who]; sk, skd = c["skin"]; h, hd = c["hair"]; st = c["style"]
    back = front = ""
    if st == "curl":
        cs = [(-32,-60,16),(-43,-80,18),(-41,-104,19),(-25,-125,20),(0,-134,20),(24,-126,16),(-14,-100,27),(-22,-76,20)]
        front = f'<g fill="{h}">' + "".join(f'<circle cx="{x}" cy="{y}" r="{r}"/>' for x,y,r in cs) + '</g>' + ln("M-28,-114 q12,-16 27,-9 M-41,-88 q7,-11 18,-7 M2,-128 q10,-6 18,1 M-36,-66 q5,-8 13,-5 M-16,-96 q9,-9 18,-3", hd, 4.5)
    elif st == "short":
        front = shp("M37,-111 C32,-142 -8,-150 -30,-133 C-50,-116 -46,-78 -33,-57 L-19,-57 C-16,-66 -19,-79 -13,-88 C-6,-99 -2,-107 8,-110 C18,-112 28,-107 37,-111Z", h) + ln("M-30,-104 C-22,-122 -4,-130 14,-128 M-34,-86 C-32,-94 -28,-100 -24,-104", hd, 4)
    elif st == "bob":
        front = shp("M42,-106 C40,-142 -4,-152 -32,-133 C-58,-114 -56,-70 -47,-40 C-34,-30 -10,-32 5,-42 C7,-60 2,-78 8,-92 C18,-98 34,-98 42,-106Z", h) + ln("M34,-112 C16,-112 -2,-102 -6,-82 C-9,-68 -5,-54 -7,-42 M28,-122 C6,-124 -16,-112 -22,-90", hd, 5)
    elif st == "crop":
        front = shp("M41,-106 C46,-138 8,-150 -22,-138 C-48,-126 -46,-84 -34,-62 L-22,-62 C-18,-70 -20,-80 -12,-90 C-4,-98 2,-104 12,-106 C24,-108 34,-104 41,-106Z", h) + shp("M-35,-64 L-20,-61 C-17,-70 -19,-80 -11,-91 C-20,-94 -34,-88 -38,-78Z", hd)
    elif st == "pony":
        back = shp("M-34,-112 C-72,-128 -92,-92 -82,-56 C-80,-46 -72,-42 -70,-48 C-68,-66 -56,-78 -38,-86Z", h) + ln("M-50,-104 C-68,-98 -74,-80 -74,-62", hd, 4)
        front = shp("M39,-108 C34,-142 -8,-149 -30,-132 C-48,-116 -46,-84 -34,-64 L-20,-64 C-17,-76 -14,-88 -2,-98 C10,-106 26,-104 39,-108Z", h) + ln("M39,-113 C18,-119 -16,-112 -37,-84", "#2A9D8F", 12)
    elif st == "cap":
        back = shp("M-42,-98 C-46,-78 -40,-64 -32,-56 L-19,-58 L-12,-88 L-6,-100Z", h)
        front = shp("M42,-101 C44,-142 -4,-152 -30,-134 C-44,-123 -46,-106 -43,-94 C-14,-104 14,-104 42,-101Z", COBALT) + shp("M22,-107 C46,-112 74,-104 84,-94 C84,-89 79,-88 73,-89 C54,-96 38,-98 22,-97Z", "#0F2B60") + ln("M2,-143 C-6,-130 -8,-116 -7,-104", "#0F2B60", 3.5)
    elif st == "bun":
        back = f'<circle cx="-50" cy="-108" r="21" fill="{h}"/>' + ln("M-60,-112 q8,-12 20,-6 M-60,-101 q10,8 20,-1", hd, 4) + ln("M-74,-126 L-34,-94", SUN, 5)
        front = shp("M40,-106 C34,-142 -8,-149 -30,-132 C-48,-116 -46,-82 -32,-58 L-18,-62 C-18,-84 -4,-102 40,-106Z", h) + ln("M26,-120 C0,-122 -22,-112 -32,-92 M-2,-108 C-14,-102 -22,-92 -24,-78", hd, 4)
    elif st == "bald":
        front = shp("M-37,-90 C-41,-72 -36,-60 -28,-52 L-18,-56 C-20,-68 -18,-78 -11,-86 C-18,-94 -30,-94 -37,-90Z", h) + shp("M50,-57 C55,-34 45,-10 25,-12 C2,-14 -16,-38 -20,-62 C-8,-56 0,-47 14,-51 C26,-61 42,-62 50,-57Z", h) + ln("M8,-38 C12,-30 18,-24 24,-22 M24,-42 C27,-34 30,-28 34,-26", hd, 3.5) + ln("M-2,-122 q10,-5 20,-2", "#F6D3B6", 5)
    ear = "" if st == "bob" else f'<ellipse cx="-9" cy="-73" rx="9.5" ry="13" fill="{sk}"/>' + ln("M-7,-80 q-8,2 -5,11", skd, 3.5)
    eb = hd if st in ("curl","short","cap","bald") else h
    face = (f'<circle cx="21" cy="-58" r="9" fill="#E2785C" opacity=".32"/>' + ln("M24,-101 Q33,-106 41,-101", eb, 4.5)
            + f'<ellipse cx="33" cy="-82" rx="3.8" ry="5" fill="{INK}"/>' + (ln("M15,-84 l-7,-4 M15,-79 l-8,1", skd, 2.6) if c["old"] and not c["glasses"] else ""))
    mouth = ln("M46,-51 Q36,-43 27,-50", "#8E3B2C", 4.5) if st != "bald" else ln("M46,-48 Q38,-42 31,-47", "#8E3B2C", 4.5)
    gl = f'<g fill="none" stroke="{INK}" stroke-linecap="round" stroke-width="4"><circle cx="32" cy="-82" r="13"/><path d="M19,-84 L-6,-80"/></g>' if c["glasses"] else ""
    if st == "bob": gl += f'<circle cx="0" cy="-54" r="4.5" fill="{SUN}"/>'
    return f'''<g transform="translate({neck[0]:.1f} {neck[1]:.1f}) rotate({ang:.1f}) translate(0 11)">{back}
<path d="M-25,14 C-21,-6 -23,-30 -21,-54 L18,-42 C16,-22 19,-4 25,12Z" fill="{skd}"/>
<path d="M-32,-80 C-34,-120 -10,-133 8,-131 C32,-129 43,-113 43,-95 C44,-87 55,-76 55,-70 C55,-66 50,-65 47,-64 C48,-57 48,-49 43,-42 C36,-32 20,-29 7,-33 C-18,-38 -31,-54 -32,-80Z" fill="{sk}"/>
{front}{ear}{face}{mouth}{gl}</g>'''

def shoe(a, c, tilt=0, far=False):
    up = shade(c, .78) if far else c
    sole = "#D3DBE5" if far else "#FFFFFF"
    return (f'<g transform="translate({a[0]:.1f} {a[1]:.1f}) rotate({tilt})"><path d="M-22,-12 C-27,2 -27,12 -25,20 L71,20 C73,7 60,3 46,0 C34,-3 26,-9 21,-16 C8,-10 -8,-9 -22,-12Z" fill="{up}"/>'
            f'<path d="M-28,17 H73 Q76,30 68,30 H-23 Q-31,30 -28,17Z" fill="{sole}"/><path d="M-24,30 H69" stroke="{INK}" stroke-width="5" stroke-linecap="round"/>'
            f'<path d="M27,-4 l-8,9 M37,0 l-7,8" stroke="{sole}" stroke-width="4" stroke-linecap="round"/></g>')

def shade(c, k): return "#" + "".join(f"{int(int(c[i:i+2],16)*k):02X}" for i in (1,3,5))

def dumbbell(c, far=False):
    """Sun-yellow plates so the weight never disappears against trousers."""
    k, e = (SUN_D, "#8A5E0A") if far else (SUN, INK)
    return (f'<g transform="translate({c[0]:.1f} {c[1]:.1f})"><rect x="-34" y="-5.5" width="68" height="11" fill="{"#6B788C" if far else INK}"/>'
            + "".join(f'<rect x="{x}" y="{-h/2}" width="{w}" height="{h}" rx="7" fill="{k}" stroke="{e}" stroke-width="4"/>' for x,w,h in [(-64,13,34),(-52,20,54),(51,13,34),(32,20,54)]) + '</g>')

def hand(w, ang, grip, sk, skd):
    if grip:
        g = f'<rect x="-6" y="-15" width="31" height="30" rx="12" fill="{sk}"/>' + ln("M4,-6 h13 M4,1 h14 M4,8 h12", skd, 2.8)
    else:
        g = shp("M-6,-10.5 C6,-13 16,-13 25,-10 C34,-8 42,-4 42,1 C42,6 34,7 27,8 C16,11 4,11 -6,10.5Z", sk) + ln("M8,-3 C15,1 22,2 28,0 M29,4 h9", skd, 2.8)
    return f'<g transform="translate({w[0]:.1f} {w[1]:.1f}) rotate({ang-90:.1f})">{g}</g>'

def person(who, hip, lean, ankle, near, far, ankle_f=None, tilt=0, head_a=None, hold=None, hold_far=None, extra="", tilt_f=None):
    c = CAST[who]; b = c["b"]; top, topd = c["top"]; leg, legd = c["leg"]; sk, skd = c["skin"]
    slv, slvd = SLEEVE.get(who, (top, topd)); sh = P(hip, lean, TORSO)
    tilt0 = tilt
    def limb(a, isfar):
        tilt = tilt_f if isfar and tilt_f is not None else tilt0
        k = ik(hip, a, THIGH, SHANK, -1); col = legd if isfar else leg; s = ""
        up = P(a, 0, 1); L = math.hypot(a[0]-k[0], a[1]-k[1]); u = ((a[0]-k[0])/L, (a[1]-k[1])/L)
        end = (a[0]-u[0]*16, a[1]-u[1]*16)
        if c.get("shorts"):
            s += shp([cone(hip, k, 32, 23), cone(k, (a[0]-u[0]*96, a[1]-u[1]*96), 22, 21), cone((a[0]-u[0]*96, a[1]-u[1]*96), a, 21, 12)], skd if isfar else sk)
            s += shp(cone((a[0]-u[0]*26, a[1]-u[1]*26), a, 15, 14), "#D8DFE8" if isfar else "#FFFFFF")
            s += shoe(a, c["shoe"], tilt, isfar)
            body, _, cuff = tube(hip, (hip[0]+(k[0]-hip[0])*.78, hip[1]+(k[1]-hip[1])*.78), 39*b, 32)
            return s + shp(body, col) + ln(cuff, "#FFFFFF" if not isfar else "#C9D4E2", 4)
        s += shp(cone(end, a, 12, 13), "#D8DFE8" if isfar else "#FFFFFF") + shoe(a, c["shoe"], tilt, isfar)
        body, _, cuff = tube(k, end, 27, 20)
        s += shp([cone(hip, k, 39*b, 27)] + body, col)
        if not isfar:
            s += ln(cuff, legd, 4)
            if c["cloth"] == "track": s += ln(f"M{hip[0]:.1f},{hip[1]:.1f} L{k[0]:.1f},{k[1]:.1f} L{end[0]:.1f},{end[1]:.1f}", top, 6)
        return s
    def arm(spec, isfar):
        w, side, ha, grip = spec; e = ik(sh, w, UARM, FARM, side)
        s1, s2 = (skd, shade(skd,.85)) if isfar else (sk, skd); col = slvd if isfar else slv
        if ha is None: ha = 90 + math.degrees(math.atan2(w[1]-e[1], w[0]-e[0]))
        s = shp([cone(sh, e, 19, 16.5), cone(e, w, 16.5, 11)], s1) + hand(w, ha, grip, s1, s2)
        at = lambda p, q, t: (p[0]+(q[0]-p[0])*t, p[1]+(q[1]-p[1])*t)
        r = 27*min(b, 1.05)
        if c["sleeve"] == "short": body, sides, cuff = tube(sh, at(sh, e, .70), r, 25)
        else:
            t = .86 if c["sleeve"] == "long" else .42
            b2, sides, cuff = tube(e, at(e, w, t), 20, 15 if t > .5 else 18)
            body = b2 + [cone(sh, e, r, 20)]
            sides = [z for z in tube(sh, e, r, 20)[1]] + sides
        s += shp(body, col)
        if not isfar:
            s += ln(" ".join(sides), slvd, 4) + ln(cuff, slvd if c["cloth"] not in ("track","polo") else "#FFFFFF", 4.5)
            if c["cloth"] == "track": s += ln(f"M{sh[0]:.1f},{sh[1]:.1f} L{e[0]:.1f},{e[1]:.1f} L{at(e,w,.8)[0]:.1f},{at(e,w,.8)[1]:.1f}", "#FFFFFF", 6)
        return s
    s = arm(far, True)
    if hold_far: s = dumbbell(hold_far, True) + s
    s += limb(ankle_f or (ankle[0]+20, ankle[1]), True) + limb(ankle, False)
    s += head(P(sh, lean, 14), lean*.6 if head_a is None else head_a, who)
    s += torso(who, hip, lean)
    if hold: s += dumbbell(hold)
    return s + extra + arm(near, False)

def torso(who, hip, lean):
    c = CAST[who]; b = c["b"]; top, d = c["top"]; i = next(_id); belly = 6 if b > 1.05 else 0
    path = (f"M-23,-194 C-42,-186 -45,-160 -43,-134 C-41,-104 -33,-80 -36,-52 C-39,-28 -44,-8 -43,18 C-16,29 16,29 {44+belly},18 C{52+belly},-8 {53+belly},-40 {48+belly/2},-78 "
            f"C46,-108 47,-132 39,-160 C35,-178 28,-190 21,-194 C8,-186 -10,-186 -23,-194Z")
    x = shp("M-70,-210 L-22,-210 C-30,-150 -26,-110 -20,-70 C-24,-40 -28,0 -28,40 L-70,40Z", d, extra='opacity=".55"')
    k = c["cloth"]; W = "#FFFFFF"
    if k == "cardigan": x += shp("M10,-200 L30,-200 C48,-150 60,-60 60,40 L36,40 C38,-40 34,-120 10,-200Z", "#F4EFE4") + ln("M12,-196 C34,-120 38,-40 36,40", d, 5) + "".join(f'<circle cx="{x0}" cy="{y0}" r="4" fill="{SUN}"/>' for x0,y0 in [(22,-112),(26,-68),(27,-24)])
    if k == "vest": x += ln("M-60,8 C-16,22 16,22 70,8", d, 9) + "".join(ln(f"M{x0},-200 L{x0+4},4", d, 2.5) for x0 in (12,26,40))
    if k == "track": x += ln("M30,-200 C44,-130 48,-60 46,30", W, 5) + shp("M-60,4 C-16,18 16,18 70,4 V40 H-60Z", d)
    if k == "henley": x += ln("M33,-186 C40,-168 42,-150 44,-132", d, 5) + "".join(f'<circle cx="{x0}" cy="{y0}" r="3.2" fill="{W}"/>' for x0,y0 in [(34,-166),(37,-148)])
    if k == "polo": x += ln("M32,-184 C38,-166 41,-150 42,-134", d, 5) + ln("M-60,12 C-16,26 16,26 70,12", d, 4)
    if k == "tang": x += ln("M29,-190 C42,-130 46,-60 45,30", d, 4) + "".join(ln(f"M{x0-13},{y0} h17", SUN, 5) for x0,y0 in [(38,-150),(43,-112),(45,-74),(47,-36)])
    if k == "crew": x += ln("M-60,12 C-16,26 16,26 70,12", d, 4)
    col = {"polo": shp("M-25,-198 C-10,-188 10,-188 22,-198 L36,-176 L18,-168 L4,-184 C-8,-182 -20,-184 -28,-188Z", W),
           "tang": shp("M-24,-206 C-10,-198 10,-198 23,-204 L25,-190 C10,-182 -12,-182 -26,-191Z", d),
           "track": shp("M-25,-212 C-10,-204 10,-204 24,-210 L27,-189 C10,-180 -14,-180 -28,-190Z", d),
           "vest": shp("M-24,-203 C-10,-194 10,-194 23,-202 L30,-180 L16,-184 C2,-180 -14,-182 -27,-190Z", SLEEVE["zhen"][0]),
           "cardigan": shp("M-24,-200 C-10,-190 12,-190 24,-200 L27,-186 C12,-178 -12,-180 -27,-190Z", d)}.get(k, shp("M-24,-200 C-10,-190 10,-190 22,-200 L26,-188 C10,-178 -12,-180 -27,-190Z", SLEEVE.get(who, (0, d))[1] if k == "raglan" else d))
    return (f'<g transform="translate({hip[0]:.1f} {hip[1]:.1f}) rotate({lean:.1f}) scale({b} 1)"><clipPath id="t{i}"><path d="{path}"/></clipPath>'
            f'<path d="{path}" fill="{top}"/><g clip-path="url(#t{i})">{x}</g>{col}</g>')

def rect(x, y, w, h, c, r=4): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{c}"/>'
def table(x, w=210, y=425, inset=20):
    return rect(x+inset, y+14, 16, FLOOR-y-14, WOOD_D) + rect(x+w-inset-16, y+14, 16, FLOOR-y-14, WOOD_D) + rect(x+inset, y+18, w-2*inset, 26, WOOD_D, 0) + rect(x, y, w, 22, WOOD, 7)
def chair(x):
    s = FLOOR-172
    return (rect(x+4, s+12, 15, FLOOR-s-12, WOOD_D) + rect(x+146, s+12, 15, FLOOR-s-12, WOOD_D) + rect(x+4, s+98, 150, 10, WOOD_D) + rect(x+8, s+16, 148, 16, WOOD_D, 0)
            + rect(x, s-196, 19, 214, WOOD, 9) + rect(x, s, 172, 21, WOOD, 8))
def arrow(p, q):
    t = math.atan2(q[1]-p[1], q[0]-p[0]); s = 44
    a, b = [(q[0]-s*math.cos(t+k), q[1]-s*math.sin(t+k)) for k in (.74, -.74)]
    return ln(f"M{p[0]},{p[1]} L{q[0]},{q[1]} M{a[0]:.1f},{a[1]:.1f} L{q[0]},{q[1]} L{b[0]:.1f},{b[1]:.1f}", BLUE, 20)

def sit(up, who="min", wall=True):
    """Chair back touches the wall, matching the safety check. Round 4 had dropped the wall."""
    s = (rect(96, 60, 50, FLOOR-60, WALL, 0) if wall else "") + chair(150)
    if not up:
        hip = (285, FLOOR-172-37); sh = P(hip, 6, TORSO)
        return s + person(who, hip, 6, (425, ANKLE), ((sh[0]+84, hip[1]-34), 1, 104, False), ((sh[0]+104, hip[1]-32), 1, 104, False), head_a=1)
    hip = (412, ANKLE-289); sh = P(hip, 1, TORSO)
    return s + person(who, hip, 1, (420, ANKLE), ((sh[0]+10, sh[1]+204), 1, 176, False), ((sh[0]+32, sh[1]+202), 1, 172, False), head_a=0) + arrow((560, 560), (560, 350))
def push(deep, who="min"):
    a, th = (315, ANKLE), (26 if deep else 15.5); hip = P(a, th, 289)
    return (rect(664, 40, 60, FLOOR-40, WALL, 0) + person(who, hip, th, a, ((632, 285), 1, 5, False), ((634, 268), 1, 5, False), head_a=th*.8)
            + (arrow((285, 215), (415, 215)) if deep else ""))
def row(pull, who="min"):
    hip = (285, ANKLE-268); sh = P(hip, 50, TORSO); w = (sh[0]-62, sh[1]+92) if pull else (sh[0]+2, sh[1]+206)
    return (table(520) + person(who, hip, 50, (300, ANKLE), (w, 1, 180, True), ((572, 405), -1, 110, False), ankle_f=(345, ANKLE), head_a=28, hold=P(w, 180, 10))
            + (arrow((470, 640), (470, 500)) if pull else ""))
def hinge(down, who="min"):
    hip, lean, h = ((298, ANKLE-262), 58, 34) if down else ((394, ANKLE-288), 1, 0)
    sh = P(hip, lean, TORSO); w = (sh[0]-8, sh[1]+204) if down else (sh[0]+28, sh[1]+203); f = P(w, 180, 10)
    return (person(who, hip, lean, (400, ANKLE), (w, 1, 180, True), ((w[0]+22, w[1]-4), 1, 180, True), head_a=h, hold=f, hold_far=(f[0]+22, f[1]-4))
            + (arrow((225, 440), (105, 440)) if down else ""))
def heel(up, who="min"):
    t, a = (30 if up else 0), (352, ANKLE)
    if up:
        toe, r = (418, ANKLE+30), math.radians(t); dx, dy = a[0]-toe[0], a[1]-toe[1]
        a = (toe[0]+dx*math.cos(r)-dy*math.sin(r), toe[1]+dx*math.sin(r)+dy*math.cos(r))
    hip = (a[0]+8, a[1]-288)
    return (table(430, 270, inset=44) + person(who, hip, 5, a, ((452, 398), 1, 112, False), ((468, 398), 1, 112, False), tilt=t, head_a=1)
            + (arrow((245, 715), (245, 585)) if up else ""))
def carry(on, who="min"):
    """Exercise 6, stand tall holding one weight. New in round 5."""
    hip = (345, ANKLE-288); sh = P(hip, 1, TORSO); far = ((458, 398), 1, 112, False)
    t = table(432, 250, inset=44)
    if on:
        w = (sh[0]+6, sh[1]+204); return t + person(who, hip, 1, (350, ANKLE), (w, 1, 180, True), far, head_a=0, hold=P(w, 180, 10))
    return t + dumbbell((596, 398)) + person(who, hip, 1, (350, ANKLE), ((sh[0]+10, sh[1]+204), 1, 176, False), far, head_a=0)
def stand(who, mode=0):
    """Relaxed standing portrait for the character sheet."""
    hip = (200, ANKLE-288); sh = P(hip, 1, TORSO); far = ((sh[0]+34, sh[1]+202), 1, 172, False); hold = None; extra = ""
    if mode == 1: near = ((sh[0]-20, hip[1]-18), 1, 120, False)
    elif mode == 2: w = (sh[0]+10, sh[1]+203); near = (w, 1, 180, True); hold = P(w, 180, 10)
    elif mode == 3: near = ((sh[0]+92, sh[1]+100), 1, 88, True); extra = f'<g transform="translate({sh[0]+82:.0f},{sh[1]+52:.0f}) scale(.23)">{mug("","","",False)}</g>'
    else: near = ((sh[0]+12, sh[1]+204), 1, 176, False)
    return person(who, hip, 1, (205, ANKLE), near, far, head_a=0, hold=hold, extra=extra)

def mug(top="", big="", bottom="", chips=True, steam=False, shadow=True):
    """Enamel mug, about 400 x 360. Rolled rim, blue foot, one highlight, one flat shade."""
    B = COBALT; i = next(_id)
    body = "M46,54 L55,304 Q57,338 90,340 L270,340 Q303,338 305,304 L314,54Z"
    s = f'<ellipse cx="186" cy="343" rx="150" ry="11" fill="{INK}" opacity=".13"/>' if shadow else ""
    if steam: s += ln("M128,-8 C108,-34 148,-52 128,-82 M182,-14 C160,-44 204,-64 182,-98 M236,-8 C216,-34 256,-52 236,-82", "#fff", 11)
    h = "M300,112 C366,98 394,136 386,186 C379,232 346,256 296,250"
    s += ln(h, B, 38) + ln(h, "#fff", 21)
    s += f'<clipPath id="m{i}"><path d="{body}"/></clipPath><path d="{body}" fill="#fff"/><g clip-path="url(#m{i})"><path d="M262,40 C272,140 268,250 246,350 H330 V40Z" fill="#DFE9F3"/><rect x="30" y="316" width="300" height="30" fill="{B}"/><path d="M76,96 L82,268" stroke="#E9F0F7" stroke-width="13" stroke-linecap="round"/></g>'
    s += f'<ellipse cx="180" cy="54" rx="134" ry="25" fill="#B9CFE6"/><path d="M52,60 C80,76 280,76 308,60 C300,40 60,40 52,60Z" fill="#fff" opacity=".45"/><ellipse cx="180" cy="54" rx="134" ry="25" fill="none" stroke="{B}" stroke-width="17"/>' + ln("M88,37 C110,32 140,30 162,30", "#6F92CC", 5)
    if chips: s += f'<path d="M262,276 q10,-12 20,-3 q12,6 5,17 q-8,9 -18,4 q-13,-5 -7,-18Z" fill="{INK}"/><path d="M70,206 q8,-6 11,2 q3,8 -5,9 q-9,-1 -6,-11Z" fill="{INK}"/>'
    return s + (f'<g text-anchor="middle" fill="{B}"><text x="172" y="126" font-size="32" font-weight="600" font-family="PingFang SC">{top}</text>'
        f'<text x="172" y="246" font-size="136" font-weight="700" font-family="DIN Alternate">{big}</text><text x="172" y="290" font-size="32" font-weight="600" font-family="PingFang SC">{bottom}</text></g>')

# name, pose function, viewBox crop x and width: tight crops make the figure larger on screen
POSES = [("椅子起立", sit, 96, 520), ("推墙俯卧撑", push, 236, 470), ("单手划船", row, 170, 560), ("屁股向后推", hinge, 90, 520), ("扶稳踮脚", heel, 200, 520), ("提重站立", carry, 200, 520)]
