"""Round 7 illustration kit: "mountain and light". Adults at about 7 heads, tailored outlines instead of capsules,
one hard light plane per form, stippled plane edges, tapered knife cuts instead of outlines.
Joint maths (P, ik) comes from ../gen_images.py, so poses stay comparable with earlier rounds."""
import math, os, sys, random, itertools
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from gen_images import P, ik, TORSO, ANKLE, FLOOR, THIGH, SHANK, UARM, FARM
_id = itertools.count()
STEP = dict(plane=True, grain=True, cuts=True)   # switched off one by one on the style board

INK, PINE, MIST, CARD = "#12302E", "#173B38", "#E6ECE7", "#F7F8F3"
SOFT, SAGE, CELADON = "#435955", "#A9BFB7", "#C9D7D0"
GLOW, GLOW_D, SHI, WINE = "#F4DE9F", "#E0B25A", "#B8432A", "#6E2A3A"

# base, shade, lit
CAST = {
 "min": dict(skin=("#DDA27C","#A9674C","#F6C99E"), top=("#BF4A2E","#852E22","#E37B49"), leg=("#28435A","#192C3F","#4A6D85"), shoe=("#E9E6DA","#A9ADA2","#FFF8E4"), hair=("#2C2A31","#17171D","#5A4C4C"), cut="#B9BDBB", style="bob", cloth="knit", b=.95, sleeve=.86),
 "guo": dict(skin=("#D39A74","#9C6047","#F0C096"), top=("#35566E","#20394D","#5F8798"), leg=("#A68A62","#755D42","#D2B380"), shoe=("#5A3B2C","#38241C","#8A5C40"), hair=("#E4E7E1","#AEB8B4","#FFFBEA"), cut="#9AA6A2", style="short", cloth="jacket", b=1.06, sleeve=.30, glasses=1),
 "yue": dict(skin=("#D79B70","#A06446","#F3C391"), top=("#D29A3A","#9A6722","#F0C468"), leg=("#26393E","#16262A","#47605F"), shoe=("#B8432A","#7C2A1C","#DD6E45"), hair=("#8F9A99","#626E6E","#C5C6B8"), cut="#DDE2DE", style="pony", cloth="zip", b=.92, sleeve=.88),
 "bo":  dict(skin=("#CE946C","#98603F","#EDBB8C"), top=("#6E2A3A","#471924","#99473F"), leg=("#4A5250","#2E3635","#727A70"), shoe=("#22302F","#121C1C","#44534E"), hair=("#E9EAE3","#B3BBB6","#FFFBEA"), cut="#99A39E", style="bald", cloth="tang", b=1.0, sleeve=.90),
}
NAMES = {"min":"齐耳短发", "guo":"白短发，眼镜", "yue":"低马尾", "bo":"光头，短须"}

def f(p): return f"{p[0]:.1f},{p[1]:.1f}"
def spline(pts, first="M"):
    """Open Catmull-Rom through pts as cubic beziers."""
    s = first + f(pts[0])
    for i in range(len(pts)-1):
        a, b, c, d = pts[max(i-1,0)], pts[i], pts[i+1], pts[min(i+2,len(pts)-1)]
        k = 5.6
        s += f"C{f((b[0]+(c[0]-a[0])/k, b[1]+(c[1]-a[1])/k))} {f((c[0]-(d[0]-b[0])/k, c[1]-(d[1]-b[1])/k))} {f(c)}"
    return s
def fill(d, c, extra=""): return f'<path d="{d}" fill="{c}" {extra}/>'
def cut(a, b, w=4, bow=0, c="#fff", o=1):
    """Tapered knife mark from a to b, thickest in the middle."""
    if not STEP["cuts"]: return ""
    dx, dy = b[0]-a[0], b[1]-a[1]; L = math.hypot(dx, dy) or 1; n = (-dy/L, dx/L)
    q = lambda t, k: (a[0]+dx*t+n[0]*(bow+k), a[1]+dy*t+n[1]*(bow+k))
    return f'<path d="M{f(a)}C{f(q(.3,w*.66))} {f(q(.68,w*.66))} {f(b)}C{f(q(.68,-w*.66))} {f(q(.3,-w*.66))} {f(a)}Z" fill="{c}" opacity="{o}"/>'
def part(d, tone, dx=7, dy=-5, inner="", grain=True):
    """Form = shade colour, then the same form slid toward the light in base colour with a stippled edge."""
    i = next(_id); base, shade = tone[0], tone[1]
    g = ' filter="url(#stip)"' if grain and STEP["grain"] else ""
    if not STEP["plane"]: dx = dy = 0
    return (f'<clipPath id="p{i}"><path d="{d}"/></clipPath><path d="{d}" fill="{shade}"/><g clip-path="url(#p{i})">'
            f'<path d="{d}" fill="{base}" transform="translate({dx} {dy})"{g}/>{inner}</g>')

def defs(freq=.8):
    return f'''<defs><filter id="stip" x="-20%" y="-20%" width="140%" height="140%" color-interpolation-filters="sRGB">
<feGaussianBlur in="SourceAlpha" stdDeviation="3.2" result="b"/><feTurbulence type="fractalNoise" baseFrequency="{freq}" numOctaves="2" seed="4"/>
<feColorMatrix values="0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 1" result="z"/><feTurbulence type="fractalNoise" baseFrequency="{freq}" numOctaves="2" seed="4"/>
<feColorMatrix values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  1.5 0 0 0 -.25" result="n"/>
<feComposite in="b" in2="n" operator="arithmetic" k1="0" k2="1.6" k3="1" k4="-.8"/><feComponentTransfer><feFuncA type="linear" slope="7" intercept="-2.6"/></feComponentTransfer><feComposite in2="b" operator="over" result="m0"/>
<feComposite in="b" in2="n" operator="arithmetic" k1="0" k2="1.6" k3="1" k4="-.8"/><feComponentTransfer result="m"><feFuncA type="linear" slope="7" intercept="-2.6"/></feComponentTransfer>
<feMorphology in="SourceGraphic" operator="dilate" radius="6" result="big"/><feComposite in="big" in2="m" operator="in"/></filter>
<filter id="hand" x="-2%" y="-2%" width="104%" height="104%"><feTurbulence type="fractalNoise" baseFrequency=".035" numOctaves="2" seed="9"/><feDisplacementMap in="SourceGraphic" scale="3.2" xChannelSelector="R" yChannelSelector="G"/></filter>
<filter id="fleck" x="0" y="0" width="100%" height="100%" color-interpolation-filters="sRGB"><feTurbulence type="fractalNoise" baseFrequency=".62" numOctaves="3" seed="21"/><feColorMatrix values="0 0 0 0 .97  0 0 0 0 .97  0 0 0 0 .92  2.6 2.6 0 0 -3.25"/></filter></defs>'''
def fleck(x, y, w, h, o=.38): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" filter="url(#fleck)" opacity="{o}"/>'

def outline(a, b, c, up, low, endcap=True):
    """Tailored tube a-b-c. up/low = [(t, back, front)] along each bone; back is the wearer's rear when facing right."""
    def nrm(p, q):
        L = math.hypot(q[0]-p[0], q[1]-p[1]) or 1; return (-(q[1]-p[1])/L, (q[0]-p[0])/L)
    n1, n2 = nrm(a, b), nrm(b, c); m = (n1[0]+n2[0], n1[1]+n2[1]); L = math.hypot(*m) or 1; m = (m[0]/L, m[1]/L)
    B, F = [], []
    for (p, q, n, st) in ((a, b, n1, up), (b, c, n2, low)):
        for t, kb, kf in st:
            o = (p[0]+(q[0]-p[0])*t, p[1]+(q[1]-p[1])*t); nn = m if (st is up and t == 1) else n
            B.append((o[0]+nn[0]*kb, o[1]+nn[1]*kb)); F.append((o[0]-nn[0]*kf, o[1]-nn[1]*kf))
    return spline(B) + spline(F[::-1], "L") + "Z", B, F

def lerp(p, q, t): return (p[0]+(q[0]-p[0])*t, p[1]+(q[1]-p[1])*t)

def tones(c, mode):
    """mode: base (soft daylight), lit (inside the light beam), dim (far limbs)."""
    r = {}
    for k in ("skin","top","leg","shoe","hair"):
        b, s, l = c[k]; r[k] = {"base": (b, s), "lit": (l, b), "dim": (s, s)}[mode]
    return r

def hand(w, ang, kind, tn):
    """ang = pointing direction in P() degrees. kind: rest, wall, grip."""
    sk, sd = tn
    if kind == "grip":
        d = "M-8,-9 C0,-14 14,-14 21,-9 C26,-4 26,7 21,12 C14,16 2,15 -7,9Z"
        s = part(d, tn, 3, -3, "".join(cut((6+i*5,-9),(8+i*5,11),2.2,1,sd) for i in range(3)), False)
    elif kind == "wall":   # palm flat, fingers up; local x runs from wrist to fingertips
        d = "M-8,-8 C2,-9 12,-10 22,-9 C32,-8 42,-6 46,-2 C46,2 40,3 32,3 C22,5 12,9 4,9 C-2,9 -6,8 -8,8Z"
        s = part(d, tn, 0, -3, cut((18,-3),(44,-2),1.8,0,sd)+cut((4,3),(18,0),2,2,sd), False)
    else:
        d = "M-8,-7 C2,-9 12,-10 20,-8 C30,-6 39,-1 42,4 C43,8 38,9 33,7 C28,10 22,10 16,9 C8,11 0,9 -8,7Z"
        s = part(d, tn, 2, -3, cut((16,-1),(37,5),1.8,1,sd)+cut((8,4),(22,6),2,1,sd), False)
    return f'<g transform="translate({f(w).replace(","," ")}) rotate({ang-90:.1f})">{s}</g>'

def shoe(a, tn, tilt=0):
    up = "M-19,-14 C-22,-2 -27,10 -26,22 L69,22 C71,12 60,7 48,4 C36,1 27,-7 20,-15 C8,-10 -8,-10 -19,-14Z"
    s = part(up, tn, 5, -6, cut((22,-6),(33,-1),2.6,0,tn[1])+cut((29,-2),(40,3),2.6,0,tn[1])+cut((-24,8),(-4,14),2.4,-2,tn[1]), False)
    return f'<g transform="translate({a[0]:.1f} {a[1]:.1f}) rotate({tilt})">{s}<path d="M-28,21 H70 Q75,31 67,32 H-22 Q-30,32 -28,21Z" fill="{"#F2EEDF" if tn[0]!=tn[1] else "#8FA09A"}"/></g>'

def head(neck, ang, c, T, mode):
    sk, sd = T["skin"]; h, hd = T["hair"]; st = c["style"]; k = c["cut"]; dark = "#241D22"
    if mode == "dim": k = hd
    face = ("M4,-62 C24,-62 36,-47 38,-28 C39,-21 41,-16 40,-11 C39,-7 37,-3 38,0 C41,8 48,15 50,20 C51,25 46,27 42,28 C41,31 43,33 45,36 C45,38 42,39 41,40 "
            "C43,42 44,45 42,48 C40,50 41,53 41,56 C39,63 30,65 21,62 C8,58 -4,49 -10,37 C-14,28 -30,20 -38,8 C-50,-10 -48,-40 -28,-54 C-18,-60 -8,-62 4,-62Z")
    neckd = "M-31,-2 C-31,24 -36,44 -46,66 C-26,80 0,82 14,71 C14,62 14,54 16,40Z"
    inner = (fill("M-14,33 C-2,44 10,52 22,56 C30,58 37,58 42,55 L42,72 L-20,66Z", sd, 'opacity=".75"')          # under the jaw
             + cut((35,25),(28,42),2.4,2.5,sd) + cut((13,3),(7,-1),1.8,0,sd) + cut((13,5),(6,6),1.8,0,sd))
    feat = (f'<ellipse cx="30" cy="2.4" rx="2.7" ry="3.6" fill="{dark}"/>' + fill("M16.5,3.4 C20,-2.6 29,-4.6 36,-1.2 C30,-1.8 22,-0.2 16.5,3.4Z", dark) + cut((22,8),(33,8.4),1.5,1,sd,.8)
            + fill("M17,-13 C23,-19.5 32,-19 38,-14.5 C31,-15.5 24,-15 17,-13Z", hd if st in ("bob","pony") else h if mode!="lit" else hd)
            + cut((42.5,40),(28,36.5),2.6,-2.6,"#6B2A22") + cut((43,27),(37,25),2.2,1.5,sd))
    ear = "" if st == "bob" else part("M-6,-3 C-15,-7 -20,2 -16,11 C-14,18 -8,23 -4,19 C-1,14 -1,2 -6,-3Z", (sk, sd), 2, -1, cut((-13,3),(-7,14),2.6,-2,sd), False)
    back = front = ""
    C = lambda *a, w=3, bow=0, o=.9: cut(a[0], a[1], w, bow, k, o)
    if st == "bob":
        front = part("M40,-31 C38,-60 15,-73 -10,-69 C-44,-65 -58,-37 -54,-4 C-52,12 -48,24 -37,31 C-33,33 -30,30 -28,32 C-22,38 -14,37 -10,40 C-5,44 0,43 5,46 C7,36 4,26 4,13 C4,0 7,-9 14,-17 C23,-20 34,-24 40,-31Z", (h, hd), 6, -4,
                 C((30,-41),(1,-12),w=5,bow=8)+C((22,-50),(-9,-4),w=4,bow=12)+C((10,-59),(-22,6),w=2.6,bow=16)+C((-8,6),(-10,36),w=2.6,bow=3)+C((-24,0),(-22,32),w=2,bow=4)+C((-40,-10),(-34,24),w=2,bow=4,o=.5))
    elif st == "short":
        front = part("M39,-30 C39,-55 22,-71 -3,-70 C-37,-69 -55,-44 -50,-14 C-48,2 -43,16 -35,27 L-24,25 C-19,14 -21,4 -14,-2 L-8,-4 C-8,-16 -4,-28 4,-34 C16,-39 30,-35 39,-30Z", (h, hd), 6, -4,
                 C((32,-41),(-6,-28),w=2.6,bow=9)+C((20,-54),(-24,-24),w=2.8,bow=12)+C((0,-62),(-38,-20),w=2.6,bow=13)+C((-30,-8),(-29,20),w=2.4,bow=3)+C((-20,-14),(-20,4),w=2,bow=2))
    elif st == "pony":
        back = part("M-42,-8 C-62,2 -72,28 -66,60 C-64,70 -60,74 -57,70 C-50,48 -44,30 -30,14Z", (h, hd), 5, -3, C((-46,6),(-62,56),w=3,bow=7)+C((-40,12),(-54,48),w=2,bow=5))
        front = part("M38,-34 C33,-61 12,-71 -8,-69 C-43,-65 -58,-37 -51,-8 C-48,8 -40,18 -31,16 C-20,8 -14,-1 -4,-9 C3,-22 20,-32 38,-34Z", (h, hd), 6, -4,
                 C((31,-42),(-36,6),w=3.4,bow=15)+C((20,-54),(-42,-2),w=3,bow=17)+C((2,-62),(-47,-12),w=2.4,bow=14)+C((12,-30),(-28,10),w=2,bow=6)) + fill("M-47,-4 L-34,14 L-39,18 L-51,2Z", "#7C2A1C")
    else:
        front = part("M-44,-22 C-50,-6 -45,12 -34,26 L-23,24 C-20,14 -22,4 -15,-2 C-18,-12 -30,-22 -44,-22Z", (h, hd), 4, -2, C((-36,-14),(-32,18),w=2.4,bow=4)+C((-28,-12),(-26,14),w=2,bow=3))
        front += part("M-7,20 C0,30 14,30 27,30 C33,30 40,31 45,35 C46,38 44,39 42,40 L30,39 C33,44 38,45 44,45 C46,52 47,60 43,67 C35,74 22,71 11,65 C0,58 -9,44 -12,32Z", (h, hd), 4, -4,
                 C((2,34),(18,60),w=2.4,bow=3)+C((14,38),(28,64),w=2.4,bow=3)+C((26,48),(36,66),w=2.2,bow=2)+C((30,33),(42,36),w=1.8,bow=-1))
        front += cut((-10,-54),(16,-56),5,5,T["skin"][0] if mode=="base" else "#FFE3B8",.9)
        feat = feat.replace("#6B2A22", "#5A241E")
    if c.get("glasses"):
        feat += f'<g fill="none" stroke="{dark}" stroke-width="2.6" stroke-linecap="round"><path d="M20,-7 C26,-9 36,-9 40,-6 C41,2 38,11 31,11 C23,11 20,3 20,-7Z"/><path d="M20,-5 L-9,-1"/></g>' + fill("M22,-5 L31,-7 L25,8 C22,4 22,0 22,-5Z", "#fff", 'opacity=".28"')
    return (f'<g transform="translate({neck[0]:.1f} {neck[1]:.1f}) rotate({ang:.1f}) scale(.69) translate(5 -72)">{back}{part(neckd,(sk,sd),10,0,fill("M-12,28 C8,34 20,46 30,58 L20,72 C0,56 -14,48 -30,40Z",sd))}'
            f'{part(face,(sk,sd),6,-3,inner)}{feat}{ear}{front}</g>')

def torso(hip, lean, c, T):
    b, (t, d), cl = c["b"], T["top"], c["cloth"]; W = "#F2EEDF" if t != d else d; L = {"#F2EEDF":"#F2EEDF"}.get(W, d)
    hem = {"knit": 10, "jacket": 26, "zip": 12, "tang": 30}[cl]; bel = 8 if b > 1.03 else 0
    path = (f"M-19,-197 C-36,-190 -45,-166 -45,-140 C-45,-112 -36,-88 -35,-62 C-35,-38 -43,-16 -43,{hem} C-16,{hem+7} 18,{hem+7} {42+bel*.7},{hem} "
            f"C{45+bel},-12 {43+bel*1.5},-46 {41+bel},-72 C41,-96 43,-122 37,-150 C33,-172 26,-188 17,-198 C6,-190 -8,-190 -19,-197Z")
    x = cut((-34,-60),(8,-40),4,5,d) + cut((-40,-28),(-2,-20),3.4,4,d) + cut((-30,-92),(-6,-84),3,3,d) + cut((38,-104),(14,-86),3,-3,d)
    if cl == "knit":
        x += "".join(cut((-46+i*8,hem-15),(-45+i*8,hem+8),2.2,0,d) for i in range(13)) + fill(f"M-50,{hem-17} C-16,{hem-9} 18,{hem-9} 54,{hem-17} l0,2.4 C18,{hem-6.6} -16,{hem-6.6} -50,{hem-14.6}Z", d)
    if cl == "jacket":
        x += fill("M10,-204 C28,-180 36,-120 35,-60 C35,-20 34,10 32,40 L60,40 L60,-200Z", W) + fill("M10,-204 C28,-180 36,-120 35,-60 C35,-20 34,10 32,40 L28,40 C30,-20 31,-60 30,-90 C28,-140 22,-176 6,-200Z", d)
        x += fill("M2,-22 L27,-24 L26,8 L3,10Z", d) + fill("M4,-19 L25,-21 L24,5 L5,7Z", t) + cut((2,-16),(27,-18),2.4,0,d)
    if cl == "zip":
        x += fill("M15,-206 C28,-180 33,-160 33,-140 L37,-140 C37,-165 32,-186 22,-204Z", W) + fill("M-60,-128 C-20,-140 10,-138 50,-124 L50,-118 C10,-131 -20,-133 -60,-121Z", W, 'opacity=".85"') + fill(f"M-50,{hem-9} C-16,{hem} 18,{hem} 60,{hem-9} V{hem+12} H-50Z", d)
    if cl == "tang":
        x += cut((22,-190),(40,20),3,-13,d) + "".join(fill(f"M{x0-15},{y0-2} l15,-1.6 c5,-2 8,2 4,5 l-19,1Z", W if W!=d else d) for x0,y0 in [(34,-152),(39,-114),(41,-74),(44,-34)])
        x += cut((-42,-2),(-30,34),3,0,d)
    body = part(path, (t, d), 9, -4, x)
    col = {"knit": part("M-23,-203 C-12,-196 8,-196 18,-204 L22,-191 C10,-182 -14,-182 -27,-190Z", (t, d), 3, -4, "".join(cut((-22+i*6,-204),(-23+i*6.6,-184),1.8,0,d) for i in range(8)), False),
           "jacket": part("M-23,-206 C-12,-198 8,-198 18,-206 L31,-178 L16,-170 L6,-186 C-6,-182 -20,-184 -28,-190Z", (t, d), 3, -4, "", False),
           "zip": part("M-24,-214 C-12,-206 10,-206 22,-214 L25,-190 C10,-181 -14,-181 -28,-190Z", (t, d), 5, -3, cut((18,-212),(22,-190),3,0,W), False),
           "tang": part("M-23,-211 C-12,-204 8,-204 19,-211 L22,-191 C10,-183 -14,-183 -27,-191Z", (t, d), 5, -3, "", False)}[cl]
    return f'<g transform="translate({hip[0]:.1f} {hip[1]:.1f}) rotate({lean:.1f}) scale({b} 1)">{body}</g>', f'<g transform="translate({hip[0]:.1f} {hip[1]:.1f}) rotate({lean:.1f}) scale({b} 1)">{col}</g>'

def person(who, hip, lean, ankle, near, far, ankle_f=None, tilt=0, tilt_f=None, head_a=None, hold=None, hold_far=None, mode="base"):
    """near/far = (wrist, elbow side, hand angle or None, kind)."""
    c = CAST[who]; b = c["b"]; T = tones(c, mode); D = tones(c, "dim") if mode != "lit" else tones(c, "base"); sh = P(hip, lean, TORSO)
    def leg(a, X, tl, isfar):
        k = ik(hip, a, THIGH, SHANK, -1); t, d = X["leg"]
        z = max(0, 1-abs(math.degrees(math.atan2(k[1]-hip[1],k[0]-hip[0])-math.atan2(a[1]-k[1],a[0]-k[0])))/45)
        o, B, F = outline(hip, k, a, [(0,42*b,37*b),(.3,40*b,39*b),(.7,30+6*z,33-3*z),(1,24+11*z,29-5*z)], [(.22,26+7*z,25-2*z),(.55,27+2*z,22),(.86,24,22+z),(.95,23,24)])
        bend = abs(math.degrees(math.atan2(k[1]-hip[1],k[0]-hip[0])-math.atan2(a[1]-k[1],a[0]-k[0])))
        x = cut(lerp(k,a,.93), lerp(hip,k,.45), 2.4, 3, d, .8)
        x += cut(lerp(F[-1],B[-1],.1), lerp(F[-2],B[-2],.75), 3.4, 3, d) + cut(lerp(F[-2],B[-2],.0), lerp(F[-3],B[-3],.6), 2.8, 3, d)
        if bend > 30: x += cut(B[3], lerp(B[3],F[3],.62), 5, 4, d) + cut(lerp(B[3],B[2],.35), lerp(B[2],F[3],.6), 4, 4, d) + cut(lerp(hip,k,.02), lerp(hip,k,.36), 5, -14, d)
        hipcap = f"M{hip[0]-39*b:.1f},{hip[1]:.1f}a{39*b:.1f},{39*b:.1f} 0 1 0 {78*b:.1f},0a{39*b:.1f},{39*b:.1f} 0 1 0 {-78*b:.1f},0Z"
        sock = outline(lerp(k,a,.9), lerp(k,a,.96), a, [(0,14,14),(1,13,13)], [(1,14,16)])[0]
        return fill(sock, X["skin"][0] if who=="yue" else ("#C9CFC4" if not isfar else "#8FA09A")) + shoe(a, X["shoe"], tl) + part(hipcap+o, (t, d), 8, -4, x)
    def arm(spec, X, isfar):
        w, side, ha, kind = spec; e = ik(sh, w, UARM, FARM, side); sk, sd = X["skin"]; t, d = X["top"]
        if ha is None: ha = 90 + math.degrees(math.atan2(w[1]-e[1], w[0]-e[0]))
        fore = outline(lerp(sh,e,.8), e, w, [(0,15,15),(1,15,15)], [(.2,16,15),(.45,14,14),(.8,10,10),(1,8.5,8.5)])[0]
        s = part(fore, (sk, sd), 3, -3) + hand(w, ha, kind, (sk, sd)); z = c["sleeve"]
        low = [(.25,21,19),(z*.72,18,17),(z,15.5,15.5)] if z > .5 else [(.12,21,20),(z,20,20)]
        o, B, F = outline(sh, e, w, [(0,27*b,26*b),(.3,26*b,25*b),(.7,22,22),(1,20,21)], low)
        cap = f"M{sh[0]-26*b:.1f},{sh[1]:.1f}a{26*b:.1f},{26*b:.1f} 0 1 0 {52*b:.1f},0a{26*b:.1f},{26*b:.1f} 0 1 0 {-52*b:.1f},0Z"
        x = cut(F[3], lerp(F[3],B[3],.7), 3.6, 3, d) + cut(lerp(F[3],F[2],.5), lerp(F[2],B[3],.6), 3, 3, d) + cut(lerp(B[4],F[4],.05), lerp(B[4],F[5],.6), 3, -3, d)
        s += part(cap+o, (t, d), 5, -4, x)
        if z <= .5:                       # rolled cuff
            q1, q2 = lerp(e,w,z-.1), lerp(e,w,z+.09); s += part(outline(q1, lerp(q1,q2,.5), q2, [(0,22,22),(1,22.5,22.5)], [(1,21,21)])[0], (t, d), 3, -3, cut(lerp(q1,q2,.2),lerp(q1,q2,.21),1,0,d), False)
        else: s += cut(lerp(B[-1],B[-2],.35), lerp(F[-1],F[-2],.35), 2.8, 0, d)
        if not isfar:                     # armhole seam keeps the arm readable against the body
            r = math.radians(lean); s += cut((sh[0]-24*b*math.cos(r)+4, sh[1]-14), (e[0]*.55+sh[0]*.45-19, e[1]*.55+sh[1]*.45), 3.4, 2, d)
        return s
    body, collar = torso(hip, lean, c, T)
    s = arm(far, D, True) + (dumbbell(hold_far, True) if hold_far else "")
    s += leg(ankle_f or (ankle[0]+17, ankle[1]), D, tilt if tilt_f is None else tilt_f, True) + leg(ankle, T, tilt, False)
    s += head(P(sh, lean, 22), lean*.6 if head_a is None else head_a, c, T, mode) if False else ""
    s += body + head(P(sh, lean, 20), lean*.6 if head_a is None else head_a, c, T, mode) + collar
    return s + (dumbbell(hold, False, mode) if hold else "") + arm(near, T, False)

def dumbbell(c, far=False, mode="base"):
    """Cast iron hex weight, brass-coloured end face so it never sinks into dark trousers."""
    a, b, m = ("#A87A34","#7C5622","#33423F") if far else ("#E5B65C","#A9762B","#22302E")
    s = f'<rect x="-32" y="-5" width="64" height="10" fill="{m}"/>'
    for x in (-1, 1):
        d = f"M{x*28},-18 L{x*34},-24 L{x*50},-24 L{x*57},-17 L{x*57},17 L{x*50},24 L{x*34},24 L{x*28},18Z"
        s += part(d, (a, b), 3, -9, cut((x*40,-24),(x*40,24),2.6,0,b), False)
    return f'<g transform="translate({c[0]:.1f} {c[1]:.1f})">{s}</g>'

# ---------- poses ----------
def sit(who="min", mode="base", x=285):
    """Feet drawn back about 10 cm compared with round 5, as the round 6 audit asked."""
    hip = (x, FLOOR-172-38); sh = P(hip, 5, TORSO)
    return person(who, hip, 5, (x+108, ANKLE), ((sh[0]+84, hip[1]-19), 1, 104, "rest"), ((sh[0]+104, hip[1]-15), 1, 104, "rest"), ankle_f=(x+134, ANKLE), head_a=0, mode=mode)
PUSH_ANKLE, PUSH_WALL = 350, 664
def push(th, who="min", mode="base"):
    """th = body lean. 12 = arms straight, 22 = chest near the wall. Round 5 stood too far away with bent start arms."""
    a = (PUSH_ANKLE, ANKLE); hip = P(a, th, 289)
    return person(who, hip, th, a, ((PUSH_WALL-14, 268), 1, 2, "wall"), ((PUSH_WALL-13, 252), 1, 2, "wall"), head_a=th*.75, mode=mode)
def row(pull, who="yue", mode="base"):
    hip = (285, ANKLE-268); sh = P(hip, 48, TORSO); w = (sh[0]-66, sh[1]+88) if pull else (sh[0]+2, sh[1]+205)
    return person(who, hip, 48, (300, ANKLE), (w, 1, 180, "grip"), ((578, 406), -1, 104, "rest"), ankle_f=(348, ANKLE), head_a=24, hold=P(w, 180, 7), mode=mode)
def hinge(down, who="bo", mode="base"):
    hip, lean, h = ((318, ANKLE-272), 40, 24) if down else ((394, ANKLE-288), 1, 0); sh = P(hip, lean, TORSO)
    w = (sh[0]-6, sh[1]+205) if down else (sh[0]+20, sh[1]+205); g = P(w, 180, 7)
    return person(who, hip, lean, (392, ANKLE), (w, 1, 180, "grip"), ((w[0]+22, w[1]-4), 1, 180, "grip"), head_a=h, hold=g, hold_far=(g[0]+22, g[1]-4), mode=mode)
def stand(who, pose=0, mode="base"):
    hip = (200, ANKLE-288); sh = P(hip, 1, TORSO); far = ((sh[0]+34, sh[1]+202), 1, 168, "rest"); hold = None
    if pose == 1: near = ((sh[0]-14, hip[1]-14), 1, 122, "rest")
    elif pose == 2: w = (sh[0]+6, sh[1]+206); near = (w, 1, 180, "grip"); hold = P(w, 180, 7)
    elif pose == 3: near = ((sh[0]+88, sh[1]+118), 1, 80, "grip")
    else: near = ((sh[0]+10, sh[1]+206), 1, 172, "rest")
    return person(who, hip, 1, (200, ANKLE), near, far, ankle_f=(226, ANKLE), head_a=0, hold=hold, mode=mode)

# ---------- objects ----------
WOOD = {"base": ("#8A5A3B","#5E3A28"), "lit": ("#C98F56","#8A5A3B")}
def rect(x, y, w, h, c): return f'<path d="M{x},{y}h{w}v{h}h{-w}z" fill="{c}"/>'
def chair(x, mode="base"):
    a, d = WOOD[mode]; s = FLOOR-172
    leg = lambda x1, x2: f"M{x1},{s+8} h15 L{x2+11},{FLOOR} h-9 L{x1},{s+8}Z"
    g = fill(leg(x+10,x+4), d) + fill(leg(x+140,x+148), d) + rect(x+14, s+92, 136, 7, d)
    g += part(f"M{x+4},{s-196} C{x+10},{s-203} {x+18},{s-202} {x+19},{s-194} L{x+22},{s+14} H{x+6} Z", (a, d), 4, 0, "", False)
    g += part(f"M{x-1},{s} H{x+166} C{x+173},{s} {x+173},{s+17} {x+164},{s+18} H{x+2}Z", (a, d), 0, -7, "".join(cut((x+20+i*34,s+5+i%2*3),(x+62+i*34,s+6),1.6,1,d) for i in range(4)), False)
    return g
def table(x, y, w, mode="base"):
    a, d = WOOD[mode]
    return (fill(f"M{x+18},{y+12} h18 L{x+30},{FLOOR} h-9Z", d) + fill(f"M{x+w-36},{y+12} h18 L{x+w-21},{FLOOR} h-9Z", d) + rect(x+22, y+16, w-44, 20, d)
            + part(f"M{x},{y} H{x+w} V{y+18} H{x+3}Z", (a, d), 0, -7, "".join(cut((x+14+i*52,y+5+i%2*3),(x+72+i*52,y+6),1.8,1,d) for i in range(int(w/52))), False))
def cup(x, y, mode="base", s=1):
    """The old enamel mug survives as one small object on the table."""
    a, d = {"base": ("#DCE3DC","#A3B4AD"), "lit": ("#FFF8E2","#DCC890")}[mode]
    return (f'<g transform="translate({x} {y}) scale({s})"><path d="M36,-38 c18,-4 20,22 -2,24" fill="none" stroke="{d}" stroke-width="6"/>' + part("M-2,-48 H38 L35,-3 Q34,0 30,0 H6 Q2,0 1,-3Z", (a, d), 7, 0, "", False)
            + rect(-4, -51, 44, 5, PINE) + fill("M27,-14 q5,-4 6,1 q-1,5 -6,3Z", PINE) + '</g>')
def narcissus(x, y, mode="base"):
    """Water narcissus in a shallow celadon bowl: the January flower."""
    g1, g2 = ("#3F6B58","#274A40") if mode == "base" else ("#8AA45E","#4E7A55"); r = random.Random(3); s = ""
    for i, (dx, h) in enumerate([(-34,96),(-20,132),(-8,150),(4,118),(16,142),(30,104),(40,80)]):
        a, b = (x+dx*.35, y-18), (x+dx*1.25, y-18-h); s += cut(a, b, 11, dx*.18, g1 if i%2 else g2)
    for dx, dy in [(-30,-150),(-2,-186),(26,-168),(48,-128),(-48,-112)]:
        cx, cy = x+dx, y+dy+10; s += cut((x+dx*.2,y-20),(cx,cy),3.4,dx*.1,g2)
        s += "".join(f'<ellipse cx="{cx}" cy="{cy-9}" rx="5.2" ry="9.5" fill="{"#F4F1E2" if mode=="base" else "#FFFBEA"}" transform="rotate({k*60+dx} {cx} {cy})"/>' for k in range(6)) + f'<circle cx="{cx}" cy="{cy}" r="5" fill="{GLOW_D}"/>'
    a, d = {"base": ("#7FA097","#547870"), "lit": ("#CFE0C4","#93B3A0")}[mode]
    return s + part(f"M{x-54},{y-26} H{x+54} C{x+52},{y-8} {x+36},{y} {x+22},{y} H{x-22} C{x-36},{y} {x-52},{y-8} {x-54},{y-26}Z", (a, d), 8, -5, cut((x-46,y-17),(x+40,y-17),2,-2,d))

# ---------- mountain print ----------
def ridge(W, base, peaks, tone, seed, bottom, cuts=26, wob=4, pines=0):
    """One ridge = one session. Right faces catch the light and close in a triangle at the foot; knife marks follow the slope."""
    r = random.Random(seed); body, lit, mark = tone; val = []
    P0 = [(-70, base-r.uniform(5,25))] + [(x, base-h) for x, h in peaks] + [(W+70, base-r.uniform(5,25))]; full = [P0[0]]
    for i in range(len(P0)-1):
        a, b = P0[i], P0[i+1]
        if 0 < i < len(P0)-2: v = (a[0]+(b[0]-a[0])*r.uniform(.5,.64), max(a[1],b[1])+(base-max(a[1],b[1]))*r.uniform(.35,.6)); seg = [a, v, b]
        else: v = b if i else None; seg = [a, b]
        val.append(v)
        for p, q in zip(seg, seg[1:]):
            n = max(2, int(abs(q[0]-p[0])/15))
            for j in range(1, n+1):
                t = j/n; full.append((p[0]+(q[0]-p[0])*t, p[1]+(q[1]-p[1])*(t**.8 if q[1]>p[1] else t**1.25)+(0 if j==n else r.uniform(-wob,wob))))
    d = "M" + "L".join(f(p) for p in full) + f"L{W+70},{bottom}L-70,{bottom}Z"; i0 = next(_id); inner = ""
    for i, (px, h) in enumerate(peaks):
        py = base-h; v = val[i+1]; right = [p for p in full if px <= p[0] <= v[0]]; w = v[0]-px
        foot = (px+w*r.uniform(.30,.44), base+h*r.uniform(.30,.5))
        def jag(a, b, n, m):
            o = []
            for j in range(1, n):
                t = j/n; side = (1 if j%2 else -1)*r.uniform(.3,1)*m*(.4+t); o.append((a[0]+(b[0]-a[0])*t+side, a[1]+(b[1]-a[1])*t+r.uniform(-3,3)))
            return o
        spine = jag((px,py), foot, 9, 9); low = jag(v, foot, 5, 6)
        inner += "<path d=\"M" + "L".join(f(p) for p in right+low+[foot]+spine[::-1]) + f'Z" fill="{lit}"/>'
        for j in range(3):      # long gullies cut into the lit face, parallel to its fall line
            t = .2+.24*j; a = lerp((px,py), v, t); b = lerp(foot, v, t*.72); inner += cut((a[0],a[1]+h*.10), lerp(a, b, r.uniform(.55,.85)), r.uniform(2.6,5), r.uniform(-4,4), body)
        for j in range(cuts//len(peaks)):
            t = r.uniform(.10,1.1); x0 = px+(foot[0]-px)*min(t,1) - 8 - h*t*r.uniform(.05,.8); y0 = py+h*t*1.05+7; L = h*r.uniform(.12,.30)
            inner += cut((x0,y0),(x0-L*.6,y0+L),r.uniform(1.4,3.4),r.uniform(-2,2),mark,.8)
    trees = ""
    for j in range(pines):
        x = r.uniform(0, W); y = min((abs(p[0]-x), p[1]) for p in full)[1]+r.uniform(4,10); q = r.uniform(12,22)
        trees += fill(f"M{x:.1f},{y-q:.1f} L{x+q*.26:.1f},{y-q*.4:.1f} l-3,0 L{x+q*.36:.1f},{y+2:.1f} H{x-q*.36:.1f} L{x-q*.16:.1f},{y-q*.4:.1f} l-3,0Z", body)
    return trees + fill(d, body) + f'<clipPath id="r{i0}"><path d="{d}"/></clipPath><g clip-path="url(#r{i0})">{inner}</g>'

# far to near: body, lit face, knife mark. Only the newest ridge is ever red.
RIDGES = [("#BCCDC6","#EFE9CB","#DCE5DF"), ("#9DB6AF","#EBDDB0","#C6D5CD"), ("#789990","#DFC98C","#A9C0B7"), ("#517A72","#CBAE68","#8FB0A6"), ("#315E58","#B08F4C","#7A9F96"), ("#173F3C","#B8432A","#5E867E")]
SHAPE = [[(78,120),(256,158),(430,104)], [(28,88),(178,126),(362,146)], [(118,112),(300,92),(446,124)], [(52,92),(232,120),(396,82)], [(150,96),(338,112)], [(236,104),(420,84)]]
def mountains(W, H, n=6, sun=True, today=True, sky="#F3E9C6", part_of=False):
    """n sessions this month. The view is complete at every n: spacing adapts, nothing is left blank or greyed out."""
    i0 = next(_id); s = rect(0, 0, W, H, sky); k = W/440
    if sun: s += f'<circle cx="{W*.69:.0f}" cy="{H*.25:.0f}" r="{W*.12:.0f}" fill="#FFFBEA"/>'
    s += "".join(cut((W*a,H*b),(W*(a+l),H*b-4),5*k,2,"#FFFBEA",.95) for a,b,l in [(.04,.12,.32),(.20,.155,.2),(.50,.07,.34),(.10,.30,.16)])
    use = (RIDGES[:5]*3)[-(n-1):] if n > 1 else []; use = [RIDGES[max(0, 5-(n-1)+j)] if n <= 6 else RIDGES[min(4, j*5//(n-1))] for j in range(n-1)]
    use.append(RIDGES[5] if today else RIDGES[4]); top = .40 if n > 3 else .56; out = []
    for i in range(n):
        base = H*(top + (.98-top)*(i+.45)/n); q = i+max(0,6-n); red = i == n-1
        g = ridge(W, base, [(x*k, h*k*.92) for x, h in SHAPE[q % 6]], use[i], 11+q, H+20, 30, 4*k, 26 if i in (n-1, n-3) else 0)
        if i in (n-3, n-2) and n > 3: g += "".join(cut((W*a,base+H*b),(W*(a+l),base+H*b-3),9*k,1,"#F6F1DC",.85) for a,b,l in ([(-.05,.055,.45),(.2,.075,.35)] if i==n-2 else [(.55,.05,.5),(.42,.07,.3)]))
        out.append(f'<g class="rg rg{i}">{g}</g>')
    return f'<clipPath id="k{i0}"><rect width="{W}" height="{H}"/></clipPath><g clip-path="url(#k{i0})">{s}{"".join(out)}</g>'
