#!/usr/bin/env python3
"""Round 6: 18 new exercises x 2 poses, one character. python3 tools/v6/new_poses.py
Side view faces right, near arm and leg are the person's right. No. 20 is seen from behind."""
import os, sys, math
HERE = os.path.dirname(os.path.abspath(__file__)); TOOLS = os.path.dirname(HERE)
sys.path[:0] = [os.path.join(TOOLS, "v5"), os.path.join(TOOLS, "v3")]
import art
from art import *
from art import _id
from shot import shot
ROOT = os.path.dirname(TOOLS); WHO = "yue"; SEAT = FLOOR - 172
SOFT = "#44516A"

_rigid = art.shoe
def rot(v, t): r = math.radians(t); return (v[0]*math.cos(r)-v[1]*math.sin(r), v[0]*math.sin(r)+v[1]*math.cos(r))
def shoe(a, c, tilt=0, far=False):
    """Heel lifted with the ball on the floor: the shoe bends at the ball, toes stay flat."""
    dx, dy = rot((38, 30), tilt); ball = (a[0]+dx, a[1]+dy)
    if tilt <= 0 or abs(ball[1]-(ANKLE+30)) > 3: return _rigid(a, c, tilt, far)
    i = next(_id)
    return (f'<clipPath id="h{i}"><rect x="-60" y="-60" width="100" height="130"/></clipPath><clipPath id="f{i}"><rect x="36" y="-60" width="60" height="130"/></clipPath>'
            f'<g transform="translate({ball[0]-38:.1f} {ball[1]-30:.1f})"><g clip-path="url(#f{i})">{_rigid((0,0), c, 0, far)}</g></g>'
            f'<g transform="translate({a[0]:.1f} {a[1]:.1f}) rotate({tilt})"><g clip-path="url(#h{i})">{_rigid((0,0), c, 0, far)}</g></g>')
art.shoe = shoe
def lift(x, t):
    """Ankle position when the heel rises t degrees from a flat foot whose ankle was at x."""
    dx, dy = rot((-38, -30), t); return (x+38+dx, ANKLE+30+dy)
def toes(x, t):
    dx, dy = rot((22, -30), -t); return (x-22+dx, ANKLE+30+dy)

def fig(hip, lean, near_leg, far_leg, near, far=None, load=0, head_a=None, extra=""):
    """near_leg/far_leg = (ankle, tilt). near/far = (wrist, bend side, hand angle, grip). load: 1 near hand, 2 both hands."""
    far = far or ((near[0][0]+18, near[0][1]-3),) + tuple(near[1:])
    f = lambda w: P(w, 180, 10) if near[2] == 180 else P(w, near[2] or 90, 10)
    return person(WHO, hip, lean, near_leg[0], near, far, ankle_f=far_leg[0], tilt=near_leg[1], tilt_f=far_leg[1], head_a=lean*.5 if head_a is None else head_a,
                  hold=f(near[0]) if load else None, hold_far=f(far[0]) if load == 2 else None, extra=extra)
def flat(x): return ((x, ANKLE), 0)
def desk(x=430, w=250): return table(x, w, inset=44)
HANDS = ((452, 398), 1, 112, False)
S1 = (232, SEAT-37)   # sitting back against the chair
S2 = (285, SEAT-37)   # sitting on the front half
def seat(): return rect(96, 60, 50, FLOOR-60, WALL, 0) + chair(150)
def shoulder(hip, lean): return P(hip, lean, TORSO)
def upright(near=HANDS, **k): return fig((360, ANKLE-288), 5, flat(352), flat(372), near, head_a=1, **k)

def squat(k):
    if not k: return desk() + upright()
    return desk() + fig((288, ANKLE-243), 28, flat(352), flat(372), HANDS, head_a=8) + arrow((190, 330), (190, 460))
def split(k):
    y = 459 if k else 412; b = 238; t = 38 if k else 22
    return desk() + fig((332, y), 3, flat(388), (lift(b, t), t), HANDS, head_a=0) + (arrow((180, 330), (180, 460)) if k else "")
def wall_hinge(k):
    w = rect(96, 60, 50, FLOOR-60, WALL, 0)
    if not k: return w + fig((284, ANKLE-288), 1, flat(290), flat(310), ((300, 415), 1, 135, False), head_a=0)
    return w + fig((203, ANKLE-262), 42, flat(290), flat(310), ((272, 474), 1, 150, False), head_a=24) + arrow((262, 232), (172, 232))
def kickback(k):
    if not k: return desk() + upright()
    hip = (356, ANKLE-288); a = P(hip, 180+20, 287)
    return desk() + fig(hip, 9, (a, 20), flat(362), HANDS, head_a=3) + arrow((225, 560), (120, 525))
def table_push(k):
    th, t = (40, 24) if k else (30, 14); a = lift(150, t); hip = P(a, th, 289)
    s = rect(745, 40, 60, FLOOR-40, WALL, 0) + table(527, 218)
    return s + fig(hip, th, (a, t), (lift(168, t), t), ((543, 398), 1, 100, False), head_a=th*.75) + (arrow((262, 190), (350, 264)) if k else "")
def press(k):
    sh = shoulder(S1, 2); w = (sh[0]+136, sh[1]-136) if k else (sh[0]+78, sh[1]+30)
    return seat() + fig(S1, 2, flat(372), flat(392), (w, 1, 20 if not k else 45, True), load=2, head_a=0) + (arrow((470, 400), (555, 315)) if k else "")
def seat_row(k):
    sh = shoulder(S2, 42); w = (sh[0]-62, sh[1]+92) if k else (sh[0]+4, sh[1]+202)
    return seat() + fig(S2, 42, flat(440), flat(460), (w, 1, 180, True), load=2, head_a=20) + (arrow((545, 590), (545, 450)) if k else "")
def curl(k):
    sh = shoulder(S1, 2); w = (sh[0]+74, sh[1]+38) if k else (sh[0]+14, sh[1]+203)
    return seat() + fig(S1, 2, flat(372), flat(392), (w, 1, 60 if k else 180, True), load=2, head_a=0) + (arrow((470, 480), (470, 350)) if k else "")
def walk(k):
    if not k: hip, n, f = (300, ANKLE-288), flat(300), flat(320)
    else: hip, n, f = (338, ANKLE-280), flat(398), (lift(262, 26), 26)
    sh = shoulder(hip, 1); w = (sh[0]+6, sh[1]+204)
    far = ((sh[0]-40 if k else sh[0]+34, sh[1]+196), 1, 190 if k else 172, False)
    return fig(hip, 1, n, f, (w, 1, 180, True), far, load=1, head_a=0) + (arrow((470, 430), (590, 430)) if k else "")
def seat_heel(k):
    t = 30 if k else 0; sh = shoulder(S2, 4); a, b = (lift(425, t), t), (lift(445, t), t)
    return seat() + fig(S2, 4, a, b, ((sh[0]+92, S2[1]-(48 if k else 36)), 1, 104, False), head_a=0) + (arrow((350, 712), (350, 612)) if k else "")
def toe_up(k):
    if not k: return desk() + upright()
    return desk() + fig((345, ANKLE-294), 5, (toes(352, 20), -20), (toes(372, 20), -20), HANDS, head_a=2) + arrow((500, 700), (500, 600))
def tandem(k):
    if not k: return desk() + upright()
    return desk() + fig((330, ANKLE-283), 4, flat(380), flat(280), HANDS, head_a=0)
def one_leg(k):
    if not k: return desk() + upright()
    return desk() + fig((364, ANKLE-288), 3, ((338, ANKLE-62), 14), flat(368), HANDS, head_a=0) + arrow((262, 700), (262, 600))
def knee_up(k):
    sh = shoulder(S2, 3); n = ((418, ANKLE-78), 0) if k else flat(425)
    return seat() + fig(S2, 3, n, flat(445), ((S2[0]+6, SEAT-14), 1, 130, False), head_a=0) + (arrow((545, 640), (545, 520)) if k else "")
def wall_plank(k):
    th = 24 if k else 9; el = 640; shx = el-92; ax = shx - 461*math.sin(math.radians(th)); a = (ax, ANKLE); hip = P(a, th, 289); sh = shoulder(hip, th)
    ey = sh[1]+math.sqrt(UARM**2-92**2)
    return rect(664, 40, 60, FLOOR-40, WALL, 0) + fig(hip, th, (a, 0), ((ax+20, ANKLE), 0), ((el, ey-99), 1, 2, False), ((el, ey-102), 1, 2, False), head_a=th*.6) + (arrow((325, 600), (225, 600)) if k else "")
def wall_reach(k):
    hip = (444, ANKLE-288); sh = shoulder(hip, 2); w = (606, sh[1]-122) if k else (612, sh[1]+4)
    return rect(624, 0, 60, FLOOR, WALL, 0) + fig(hip, 2, flat(440), flat(460), (w, 1, 6, False), ((w[0]+2, w[1]-10), 1, 6, False), head_a=-6 if k else 0) + (arrow((300, 250), (300, 130)) if k else "")
def knee_out(k):
    hold = ((S1[0]+8, SEAT-14), 1, 130, False)
    if not k: return seat() + fig(S1, 3, flat(372), flat(392), hold, head_a=0)
    return seat() + fig(S1, 3, ((S1[0]+280, SEAT-22), -68), flat(392), hold, head_a=0) + arrow((545, 690), (545, 590))
def side_leg(k):
    """Seen from behind, facing the table."""
    c = CAST[WHO]; cx = 330; leg, legd = c["leg"]; top, topd = c["top"]; sk, skd = c["skin"]; h, hd = c["hair"]; s = desk(150, 360)
    def lower(sg, ang):
        hip = (cx+sg*24, 405); an = P(hip, 180-sg*ang, 286); kn = P(hip, 180-sg*ang, 144); u = P(an, 180-sg*ang, -14)
        o = shp(cone(P(an, 180-sg*ang, -20), an, 12, 13), "#FFFFFF")
        o += f'<g transform="translate({an[0]:.1f} {an[1]:.1f}) rotate({-sg*ang})"><path d="M-19,-12 C-27,4 -28,14 -27,22 H27 C28,14 27,4 19,-12 C8,-7 -8,-7 -19,-12Z" fill="{c["shoe"]}"/><rect x="-30" y="16" width="60" height="13" rx="6" fill="#fff"/><path d="M-26,30 H26" stroke="{INK}" stroke-width="5" stroke-linecap="round"/></g>'
        return o + shp([cone(hip, kn, 37, 26), cone(kn, u, 26, 20)], leg) + ln(f"M{hip[0]+sg*28:.0f},{hip[1]+20} L{kn[0]+sg*20:.0f},{kn[1]:.0f} L{u[0]+sg*14:.0f},{u[1]:.0f}", top, 6)
    for sg in (-1, 1):
        sh, el, wr = (cx+sg*52, 246), (cx+sg*92, 338), (cx+sg*84, 404)
        s += shp(cone(el, wr, 15, 11), sk) + f'<ellipse cx="{wr[0]}" cy="{wr[1]+8}" rx="17" ry="12" fill="{sk}"/>' + shp([cone(sh, el, 25, 19), cone(el, (wr[0]-sg*(-1), wr[1]-14), 19, 15)], topd)
    s += lower(-1, 1) + lower(1, 22 if k else 2)
    s += shp(f"M{cx-20},212 h40 v36 h-40Z", skd)
    s += shp(f"M{cx-26},232 C{cx-56},236 {cx-76},246 {cx-72},272 C{cx-66},320 {cx-54},360 {cx-60},418 C{cx-30},432 {cx+30},432 {cx+60},418 C{cx+54},360 {cx+66},320 {cx+72},272 C{cx+76},246 {cx+56},236 {cx+26},232 C{cx+10},242 {cx-10},242 {cx-26},232Z", top)
    s += shp(f"M{cx-60},402 C{cx-30},416 {cx+30},416 {cx+60},402 L{cx+61},420 C{cx+30},433 {cx-30},433 {cx-61},420Z", topd) + shp(f"M{cx-27},222 C{cx-10},230 {cx+10},230 {cx+27},222 L{cx+30},242 C{cx+12},252 {cx-12},252 {cx-30},242Z", topd)
    s += f'<ellipse cx="{cx-42}" cy="160" rx="8" ry="13" fill="{sk}"/><ellipse cx="{cx+42}" cy="160" rx="8" ry="13" fill="{sk}"/>'
    s += shp(f"M{cx-42},150 C{cx-46},82 {cx+46},82 {cx+42},150 C{cx+42},190 {cx+24},208 {cx},208 C{cx-24},208 {cx-42},190 {cx-42},150Z", h) + ln(f"M{cx-41},138 Q{cx},120 {cx+41},138", "#2A9D8F", 12)
    s += shp(f"M{cx-14},112 C{cx-40},150 {cx-34},206 {cx-6},250 C{cx+26},214 {cx+36},150 {cx+14},112Z", h, hd, 4) + ln(f"M{cx-10},140 C{cx-20},176 {cx-16},206 {cx-5},232 M{cx+9},140 C{cx+16},172 {cx+12},196 {cx+4},216", hd, 4) + ln(f"M{cx-15},116 Q{cx},106 {cx+15},116", "#2A9D8F", 12)
    return s + (arrow((455, 560), (560, 520)) if k else "")

# no, name, pose function, viewBox x, width, one-line cue, pattern
NEW = [(7,"扶桌浅蹲",squat,130,520,"像要坐下，屁股往后","蹲"),(8,"扶桌前后蹲",split,130,520,"上身直，慢慢往下","蹲"),
 (9,"碰墙弯髋",wall_hinge,60,520,"屁股往后，轻轻碰墙","髋"),(10,"扶桌后抬腿",kickback,100,580,"腿往后，腰别塌","髋"),
 (11,"推桌俯卧撑",table_push,105,700,"桌子靠墙，身体一条线","推"),(12,"坐着推举",press,96,520,"往斜上方推，别耸肩","推"),
 (13,"坐着划船",seat_row,96,520,"背挺平，手肘往后拉","拉"),(14,"坐着弯举",curl,96,520,"上臂不动，慢慢放下","拉"),
 (15,"提重慢走",walk,130,480,"小步走，身子别歪","提"),(16,"坐着踮脚",seat_heel,96,520,"脚跟抬起，脚尖不动","脚踝"),
 (17,"扶桌勾脚尖",toe_up,190,480,"脚尖抬起，脚跟不动","脚踝"),(18,"前后脚站",tandem,190,480,"一脚在前，手不离桌","平衡"),
 (19,"扶桌单脚站",one_leg,190,480,"脚离地一点就够","平衡"),(20,"扶桌侧抬腿",side_leg,110,480,"背面看：身子别歪","平衡"),
 (21,"坐着抬膝",knee_up,96,520,"坐直，左右轮流抬","腰腹"),(22,"扶墙撑住",wall_plank,190,520,"身体一条线，别憋气","腰腹"),
 (23,"扶墙抬手",wall_reach,230,480,"手贴着墙，慢慢往上滑","活动"),(24,"坐着伸腿",knee_out,96,520,"慢慢伸直，脚尖回勾","活动")]

def sheet():
    pic = lambda f, x, w, k: f'<svg style="flex:1;min-width:0" viewBox="{x} 22 {w} 723"><rect x="-300" y="725" width="1800" height="20" fill="{GROUND}"/>{f(k)}</svg>'
    cells = "".join(f'''<div><div style="display:flex;gap:4px;align-items:flex-end;height:340px;overflow:hidden">{pic(f,x,w,0)}{pic(f,x,w,1)}</div>
<div style="display:flex;align-items:baseline;gap:10px;margin-top:12px"><span style="font:700 26px 'DIN Alternate';color:{COBALT}">{n}</span><span style="font-size:26px;font-weight:600">{name}</span><span style="font-size:18px;color:{SOFT}">{pat}</span></div><div style="font-size:20px;color:{SOFT};margin-top:2px">{cue}</div></div>''' for n,name,f,x,w,cue,pat in NEW)
    return f'''<!doctype html><meta charset="utf-8"><style>*{{box-sizing:border-box;margin:0}}body{{font-family:"PingFang SC";color:{INK};background:#fff}}svg{{display:block}}</style>
<div style="padding:60px 70px"><div style="font-size:52px;font-weight:600;line-height:1.2">十八个新动作</div><div style="font-size:21px;color:{SOFT};margin-top:8px">左边开始，右边用力。编号接在现有六个动作后面。姿势是草稿，还没有经过专业人员审核。</div>
<div style="display:grid;grid-template-columns:repeat(3,1fr);gap:44px 36px;margin-top:44px">{cells}</div></div>'''

if __name__ == "__main__":
    p = os.path.join(HERE, "html", "14_new_exercises.html"); open(p, "w").write(sheet())
    print(shot([(p, os.path.join(ROOT, "mockups", "14_new_exercises.png"), 1610, 2880, 2)]))
