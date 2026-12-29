#!/usr/bin/env python3
"""Round 8 screens. python3 tools/v8/ui.py [name ...]   Writes mockups/final/."""
import os, sys
from art3 import *
from art3 import _n
for v in ("v5", "v3"): sys.path.insert(0, os.path.join(TOOLS, v))
import screens as V5
from shot import shot
OUT = os.path.join(os.path.dirname(TOOLS), "mockups", "final"); TMP = os.path.join(HERE, "html"); os.makedirs(OUT, exist_ok=True); os.makedirs(TMP, exist_ok=True)
V5.P6.update(square="#1D3F72", circle="#A8384F", begonia="#2C5B55"); V5.LINE = "#76859A"; V5.SOFT = SOFT
V5.ICON["sad"] = '<path d="M12,3.5 L22,20.5 H2Z M12,10 V14.5 M12,17.6 V17.7"/>'
V5.ICON["bell"] = '<path d="M5,17.5 H19 C17.5,15.500 17.500,13.500 17.500,10.500 a5.500,5.500 0 0 0 -11,0 C6.500,13.500 6.500,15.500 5,17.500Z M10,20.500 q2,1.200 4,0"/>'
V5.ICON["fam"] = '<circle cx="8.500" cy="8" r="3.500"/><circle cx="17" cy="10" r="2.600"/><path d="M2.500,20 C2.500,15 14.500,15 14.500,20 M16.500,15.500 C20,15.500 21.500,17.500 21.500,20"/>'
V5.ICON["cal"] += '<path d="M6.8,17.6 L10.8,12.6 L13,15 L14.3,13.6 L17.2,17.6Z" fill="currentColor" stroke="none"/>'
ic, mark, qr = V5.ic, V5.mark, V5.qr
APR = "#FBEBCB"
CSS = f'''@font-face{{font-family:"SFR";src:url("file:///System/Library/Fonts/SFNS.ttf")}}
*{{box-sizing:border-box;margin:0;padding:0}}body{{font-family:"PingFang SC";color:{INK};-webkit-font-smoothing:antialiased}}svg{{display:block}}.mk{{display:inline-block;flex:none}}
.song{{font-family:"Songti SC";font-weight:900;letter-spacing:.02em}}.din{{font-family:"DIN Alternate","PingFang SC";font-weight:700}}
.phone{{position:relative;background:#141C2B;box-shadow:0 0 0 1.5px #8893A5,0 26px 50px -22px rgba(20,36,66,.5)}}.scr{{position:relative;overflow:hidden;display:flex;flex-direction:column}}
.sb{{position:relative;z-index:8;flex:none;display:flex;justify-content:space-between;align-items:center;font:600 17px "SFR"}}
.isl{{position:absolute;left:50%;top:11px;width:122px;height:36px;margin-left:-61px;border-radius:20px;background:#000;z-index:9}}.bar{{position:absolute;left:50%;bottom:8px;width:136px;height:5px;margin-left:-68px;border-radius:3px;background:{INK};z-index:9}}
.f{{flex:1;min-height:0}}.r{{display:flex;align-items:center}}.c{{display:flex;flex-direction:column}}.sp{{justify-content:space-between}}.w{{font-weight:600}}.soft{{color:{SOFT}}}.px{{padding-left:20px;padding-right:20px}}.tc{{text-align:center}}
.b{{display:flex;align-items:center;justify-content:center;gap:10px;font-weight:600;border-radius:24px;flex:none;position:relative}}
.b1{{background:{JI};color:#fff;height:84px;font-size:32px;box-shadow:inset 0 0 0 5px {JI},inset 0 0 0 6.5px rgba(255,255,255,.5),0 4px 0 {JI_D}}}
.b2{{background:{PAPER};color:{JI};height:68px;font-size:26px;border:3px solid {JI}}}
.b3{{background:{PAPER};color:{RED};height:68px;font-size:26px;border:3px solid {RED}}}
.plate{{background:{PAPER};border:4px solid {JI};border-radius:26px;box-shadow:0 5px 12px -8px rgba(20,36,66,.45)}}
.card{{background:{PAPER};border-radius:22px;box-shadow:0 0 0 1.5px #DDE3E3}}'''
def status(t, se):
    if se: return f'<div class="sb" style="height:20px;padding:0 8px;font-size:12px"><span>{t}</span><span>100%</span></div>'
    return V5.status(t, False)
def phone(html, t="9:41", bg=CI, se=False):
    w, h = (375, 667) if se else (393, 852); r, p = (0, 0) if se else (54, 9)
    ch = "" if se else '<div class="isl"></div><div class="bar"></div>'
    return f'<div class="phone" style="width:{w+2*p}px;padding:{p}px;border-radius:{r+p}px"><div class="scr" style="width:{w}px;height:{h}px;border-radius:{r}px;background:{bg}">{status(t,se)}{ch}{html}<div style="flex:none;height:{14 if se else 38}px"></div></div></div>'

# ---------- scenes ----------
def svgbox(body, vb, st="", par="xMidYMax slice"): return f'<svg width="100%" height="100%" viewBox="{vb}" preserveAspectRatio="{par}" style="{st}">{alldefs(1)}{body}</svg>'
def terrazzo(x0, x1, y0, y1, seed=2):
    r = random.Random(seed); s = rect(x0, y0, x1-x0, y1-y0, "#E6DFD0")
    for _ in range(int((x1-x0)*(y1-y0)/420)):
        x, y, q = r.uniform(x0, x1), r.uniform(y0+8, y1), r.uniform(1.6, 5); c = r.choice(["#C9BFA9", "#B9C4C2", "#D1A98C", "#F6F1E4", "#A9B1B4"])
        s += fill(f"M{x:.0f},{y:.0f} l{q:.1f},{-q*.5:.1f} l{q*.7:.1f},{q*.6:.1f} l{-q*.8:.1f},{q*.5:.1f}Z", c)
    return s
def wall(tone=0, y=452):
    """Painted lower wall with a blue line, as in older flats; the line is also the enamel rim."""
    a, b = [(SKY, SKY2), ("#CBD9DC", "#A9C0C6"), ("#EDE3CB", "#D9CDB1")][tone]
    return rect(-600, -900, 2400, 1640, a) + rect(-600, y, 2400, FLOOR-y, b) + rect(-600, y-7, 2400, 7, JI if tone < 2 else "#7E90A8") + rect(-600, FLOOR-14, 2400, 14, mix(b, "#4A5B6E", .28)) + terrazzo(-200, 1100, FLOOR, 1000)
def pane(dx=0, o=.85):
    q = lambda u, v: (330+dx+u*262-v*150, 118+v*640)
    P4 = lambda u0, v0, u1, v1: pth([q(u0, v0), q(u1, v0), q(u1, v1), q(u0, v1)])
    return "".join(P4(a, v0, b, v1) for a, b in ((-.92,-.44), (-.36,.12)) for v0, v1 in ((.10,.47), (.51,.945)))
def window(x, y, w, h, n, today=False):
    return (rect(x-10, y-10, w+20, h+20, "#8FA6AC") + f'<svg x="{x}" y="{y}" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{mountains(w, h, n, True, today)}</svg>'
            + "".join(fill(d, "#FBFAF4") for d in (f"M{x-16},{y-16} H{x+w+16} V{y+h+16} H{x-16}Z M{x},{y} V{y+h} H{x+w} V{y}Z",)) + rect(x+w*.5-4, y, 8, h, "#FBFAF4") + rect(x-26, y+h+14, w+52, 14, "#FBFAF4") + rect(x-22, y+h+28, w+44, 5, "#8FA6AC"))
def bag(x, y): return form(f"M{x-22},{y+22} C{x-28},{y+60} {x-34},{y+100} {x-32},{y+136} C{x-10},{y+146} {x+14},{y+144} {x+28},{y+134} C{x+28},{y+96} {x+18},{y+54} {x+12},{y+22}Z", "#EFE7D2", 5, -3, ln(f"M{x-28},{y+118} H{x+26}", JI, 3)) + ln(f"M{x-20},{y+24} L{x-5},{y} L{x+10},{y+24}", "#C9BE9F", 4) + f'<circle cx="{x-5}" cy="{y}" r="5" fill="{JI}"/>'
def home_room(who, n=5, tone=0, sit_=None):
    i = next(_n)
    s = wall(tone) + f'<path d="{pane()}" fill="{SUN}" opacity="{.95 if tone==0 else .5}"/>' + window(418, 150, 250, 250, n) + bag(88, 300) + shadow(300, 170, FLOOR+10, .22)
    s += chair(124) + form("M120,547 C130,538 146,538 152,546 L156,646 C146,652 128,652 118,646Z", "#F6F1E2", 4, -2, ln("M112,628 H164 M112,636 H164", JI, 2.8)) + (sit_ or sitting(who, 199))
    s += table(470, 520, 260) + narcissus(600, 520) + mug(512, 520, .50) + bell((566, 738), .95)
    return s
def exroom(body, wallx=None, tone=0):
    s = rect(-600, -900, 2400, 1640, ["#E3ECED", "#EFE6D2"][tone]) + rect(-600, FLOOR, 2400, 300, "#DAD3C4") + rect(-600, FLOOR, 2400, 6, "#B4B9B8")
    if wallx is not None: s += (rect(wallx, -900, 900, 900+FLOOR, "#A9C0C6") + rect(wallx, -900, 8, 900+FLOOR, "#F8EBC8")) if wallx > 300 else (rect(wallx-900, -900, 900, 900+FLOOR, "#A9C0C6") + rect(wallx-8, -900, 8, 900+FLOOR, "#8BA5AE"))
    return s + body
# frame x, width and side wall for each exercise
FR = [(160, 380, 200), (240, 480, PW), (150, 560, None), (180, 420, None), (170, 430, None), (180, 430, None)]
def expic(k, eff, who):
    x, w, wx = FR[k]; cx = x+w/2; sh = shadow({0: 390, 1: 400, 2: 340, 3: 400, 4: 320, 5: 320}[k], 95, FLOOR+8, .20)
    arrow = {0: "M466,560 V400", 1: "M548,440 H620", 2: "M418,600 V500", 3: "M262,430 H196", 4: "M236,690 V620"}.get(k) if eff else None
    ar = ""
    if arrow:
        a = [float(v) for v in __import__("re").findall(r"[\d.]+", arrow)]; v_ = "V" in arrow; p0 = (a[0], a[1]); p1 = (a[0], a[2]) if v_ else (a[2], a[1]); g = math.copysign(1, (p1[1]-p0[1]) if v_ else (p1[0]-p0[0]))
        hd_ = f"M{p1[0]-17},{p1[1]-g*18} L{p1[0]},{p1[1]} L{p1[0]+17},{p1[1]-g*18}" if v_ else f"M{p1[0]-g*18},{p1[1]-17} L{p1[0]},{p1[1]} L{p1[0]-g*18},{p1[1]+17}"
        ar = ln(f"M{p0[0]},{p0[1]} L{p1[0]},{p1[1]} "+hd_, SHI, 12)
    return exroom(sh+scene_ex(k, eff, who)+ar, wx), f"{x} 74 {w} 671"

ME = "min"    # the figure chosen in these mockups; every screen uses the same one
def btn(k, t, ico="", h=None, st=""): return f'<div class="b {k}" style="{f"height:{h}px;" if h else ""}{st}">{ic(ico, 28) if ico else ""}{t}</div>'
def back(t="返回"): return f'<div class="b" style="height:52px;padding:0 18px 0 10px;background:{PAPER};color:{JI};font-size:22px;gap:2px;border:2.5px solid {JI};border-radius:18px;align-self:flex-start">{ic("back",26)}{t}</div>'
def h1(t, s=36, st=""): return f'<div class="w" style="font-size:{s}px;line-height:1.28;{st}">{t}</div>'

def home(se=False):
    return f'''<div class="abs" style="position:absolute;left:0;right:0;top:0;height:{404 if se else 560}px;border-bottom:7px solid {JI}">{svgbox(home_room(ME), "10 24 690 742" if se else "36 -92 606 864")}</div>
<div class="px r sp" style="position:relative;z-index:2;align-items:flex-start;padding-top:{4 if se else 10}px"><div><div class="song" style="font-size:{36 if se else 44}px;line-height:1.2">上午好</div><div style="font-size:22px;margin-top:3px">1 月 22 日，星期五</div></div>{btn("b2","设置","gear",56,"width:112px;font-size:22px;gap:6px;border-width:2.5px;border-radius:18px")}</div>
<div class="f"></div><div class="px" style="position:relative;flex:none"><div class="w tc" style="font-size:25px;margin-bottom:{8 if se else 12}px">这周练过 1 次</div>
<div class="b b1" style="height:{92 if se else 104}px;flex-direction:column;gap:0;border-radius:28px"><span style="font-size:38px;line-height:46px">开始练</span><span style="font-size:22px;font-weight:500;line-height:29px">18 分钟，跟着做</span></div>
{btn("b2","练习日历","cal",60 if se else 66,f"margin-top:{11 if se else 15}px")}</div>'''

def tile(body, vb): return f'<div style="width:112px;height:100%;flex:none;border-radius:17px;overflow:hidden">{svgbox(body, vb, "", "xMidYMid slice")}</div>'
def place(se=False):
    i1 = tile(exroom(chair(215), 210), "150 480 270 290"); i2 = tile(rect(-100,-100,400,400,"#E3ECED")+rect(-100,86,400,200,"#DAD3C4")+shadow(70,66,88)+shoe((62,58),"#8FA0AE",0,1,True)+shoe((46,60),CAST[ME]["shoe"] if ME!="min" else "#C9553B"), "-10 -4 150 130")
    i3 = tile(rect(-100,-300,1200,700,"#E3ECED")+rect(-100,60,900,400,"#8A5A3B")+rect(-100,60,900,12,"#C98F56")+bell((42,38),.86)+mug(122,60,.74), "-34 -52 236 190")
    row = lambda i, t: f'<div class="plate r" style="height:{112 if se else 134}px;padding:6px;gap:16px;border-width:3px">{i}<div class="w" style="font-size:27px;line-height:1.3">{t}</div></div>'
    return f'<div class="px f c" style="padding-top:{2 if se else 10}px">{back()}{h1("先准备好这几样",36,f"margin:{8 if se else 20}px 0 {8 if se else 18}px")}<div class="c" style="gap:{9 if se else 14}px">{row(i1,"椅子靠墙放稳")}{row(i2,"穿防滑的鞋")}{row(i3,"哑铃和水<br>放在桌上")}</div><div class="f"></div>{btn("b1","都准备好了",h=78 if se else 84)}</div>'
def body(se=False):
    A = ANKLE; who = ME
    fg = figure(who, (194,A-283), (201,A-443), [(17,-1,(236,A),8,.74),(-15,1,(180,A),-3,.66)], [(.86,1,(252,A-262),180,"rest",1,"back"),(-.84,(-1,.8),(206,A-382),58,"rest",1,"front")], -4, "q", 3)
    return f'''<div class="px c" style="flex:none;padding-top:{2 if se else 10}px">{back()}{h1("今天身体<br>有没有不舒服？",36,f"margin-top:{8 if se else 18}px")}<div class="soft" style="font-size:24px;line-height:1.45;margin-top:{4 if se else 10}px">比如胸口痛、气短、头晕、<br>关节特别疼</div></div>
<div class="f" style="margin-top:{10 if se else 20}px;border-bottom:7px solid {JI};border-top:7px solid {JI}">{svgbox(wall(0,470)+f'<path d="{pane(40)}" fill="{SUN}" opacity=".9"/>'+fg, "-20 112 430 170" if se else "-6 112 410 290", "", "xMidYMin slice")}</div>
<div class="px" style="padding-top:{12 if se else 22}px;flex:none">{btn("b3","有点不舒服","sad",66 if se else 72)}{btn("b1","没有，开始练",h=80 if se else 88,st=f"margin-top:{12 if se else 18}px")}</div>'''
def rest120(se=False):
    return f'''<div class="px f c" style="padding-top:{8 if se else 18}px">{h1("今天先休息",40)}
<div style="margin-top:{12 if se else 20}px;background:{PAPER};border:4px solid {RED};border-radius:26px;padding:{14 if se else 20}px 18px 18px"><div class="w" style="font-size:{26 if se else 27}px;line-height:1.42">如果胸口痛、喘不上气、<br>快要晕倒，马上打 120</div><div class="b" style="margin-top:{12 if se else 18}px;height:{78 if se else 84}px;background:{RED};color:#fff;font-size:33px">{ic("phone",32)}拨打 120</div></div>
<div style="font-size:{23 if se else 24}px;line-height:1.48;margin-top:{12 if se else 20}px">坐下来歇一歇，告诉家人一声。<br>一直不好，要去看医生。</div></div>
<div style="flex:none;height:{112 if se else 232}px;border-top:7px solid {JI};border-bottom:7px solid {JI}">{svgbox(home_room(ME,5,1), "20 238 660 200" if se else "30 232 600 356","","xMidYMin slice")}</div><div class="px" style="flex:none;padding-top:{12 if se else 18}px">{btn("b1","好，今天不练",h=76 if se else 84)}</div>'''

def topbar(a, i, n, right="隐藏图"):
    seg = "".join(f'<i style="flex:1;height:{12 if j==i else 7}px;border-radius:6px;background:{JI if j<=i else "#A9B9C6"}"></i>' for j in range(n)) if n else ""
    bar = f'<div class="r" style="gap:5px;height:12px;margin-top:8px">{seg}</div>' if n else ""
    r_ = btn("b2", right, h=54, st="width:102px;font-size:22px;border-width:2.5px;border-radius:18px") if right else ""
    return f'<div class="r sp" style="gap:16px;min-height:56px;flex:none"><div class="f"><div class="w" style="font-size:24px;line-height:1.2">{a}</div>{bar}</div>{r_}</div>'
def count(n, se, big=156, small=108): return f'<div class="din" style="font-size:{small if se else big}px;line-height:{.98 if se else 1.02};color:{JI}">{n}</div>'
def foot(se, skip=True): return f'<div class="r" style="gap:14px;flex:none;margin-top:{6 if se else 10}px">{btn("b1","暂停","pause",76 if se else 82,"flex:1.7;font-size:32px")}{btn("b2","跳过","skip",76 if se else 82,"flex:1;font-size:27px;gap:6px") if skip else ""}</div>'
def prepare(se=False):
    F = {"胸口痛": 0, "喘不上气": 1, "头晕": 2, "关节特别疼": 3}
    cell = lambda t: f'<div class="r" style="height:{64 if se else 82}px;justify-content:center;gap:8px;background:{PAPER};border:3px solid {RED};border-radius:20px;color:{RED};font-size:24px;font-weight:600">{t}</div>'
    return f'''<div class="px f c" style="padding-top:{2 if se else 8}px">{topbar("准备",0,0,None)}{h1("有这些情况，马上停",34,"text-align:center")}
<div style="display:grid;grid-template-columns:1fr 1fr;gap:{10 if se else 12}px;margin-top:{10 if se else 18}px">{"".join(cell(t) for t in F)}</div>
<div class="f c tc" style="justify-content:center">{count(38,se,180,124)}<div class="w" style="font-size:28px;line-height:1.4;margin-top:{2 if se else 8}px">用力到有点累，<br>还能说话就正好</div></div>{foot(se,False)}</div>'''
def warmup(se=False):
    b = exroom(shadow(276,80,FLOOR+8)+march(ME, 270))
    return f'''<div class="px f c" style="padding-top:{2 if se else 8}px">{topbar("热身，第 1 个",0,5)}<div class="plate" style="height:{222 if se else 286}px;margin-top:{8 if se else 14}px;overflow:hidden;flex:none">{svgbox(b,"60 96 440 660","","xMidYMax meet" if 0 else "xMidYMid meet")}</div>
<div class="f c tc" style="justify-content:center"><div class="w" style="font-size:{46 if se else 54}px;line-height:1.15">原地踏步</div>{count(24,se,148,100)}<div class="w" style="font-size:28px;line-height:1.3">慢慢来</div><div class="soft" style="font-size:24px;line-height:1.35">下一个：转转肩膀</div></div>{foot(se)}</div>'''.replace("background:%s;border:4px" % PAPER, "")
def two(k, h):
    p = lambda e, lab: f'<div class="f c" style="width:50%"><div class="f">{svgbox(*expic(k,e,ME),"","xMidYMax meet")}</div><div class="w tc" style="font-size:22px;line-height:36px;background:{PAPER};border-top:3px solid {JI}">{lab}</div></div>'
    return f'<div class="plate r" style="height:{h}px;overflow:hidden;align-items:stretch;flex:none;margin:0 -6px">{p(0,"开始")}<div style="width:4px;background:{JI}"></div>{p(1,"用力")}</div>'
def workout(se=False):
    return f'''<div class="px f c" style="padding-top:{2 if se else 8}px">{topbar("第 1 轮，第 2 个",1,6)}<div style="height:{8 if se else 14}px"></div>{two(1,236 if se else 288)}
<div class="f c tc" style="justify-content:center"><div class="w" style="font-size:{46 if se else 54}px;line-height:1.15;white-space:nowrap">推墙俯卧撑</div>{count(28,se,148,100)}<div class="w" style="font-size:28px;line-height:1.3">身体挺直，慢慢推</div><div class="soft" style="font-size:24px;line-height:1.35">下一个：单手划船</div></div>{foot(se)}</div>'''
def transition(se=False):
    b, vb = expic(2, 0, ME)
    return f'''<div class="px f c" style="padding-top:{2 if se else 8}px">{topbar("换动作",0,0,"隐藏图")}<div class="soft" style="font-size:24px;line-height:1.2;margin-top:{0 if se else 4}px;color:{INK}">下一个是</div><div class="w" style="font-size:{46 if se else 54}px;line-height:1.2">单手划船</div>
<div class="plate" style="height:{226 if se else 306}px;margin-top:{6 if se else 12}px;overflow:hidden;flex:none">{svgbox(b, "125 112 600 636","","xMidYMax meet")}</div>
<div class="f c tc" style="justify-content:center">{count(12,se,140,104)}<div class="w" style="font-size:28px;line-height:1.35">拿一只哑铃，站到桌边</div></div>{foot(se)}</div>'''
def pause(se=False):
    return f'''<div class="abs" style="position:absolute;left:0;right:0;top:0;height:{232 if se else 392}px;border-bottom:7px solid {JI}">{svgbox(home_room(ME,5,1), "-20 150 760 470" if se else "10 84 676 676")}</div><div style="flex:none;height:{212 if se else 340}px"></div>
<div class="px f c"><div class="tc" style="padding-top:{12 if se else 22}px"><div class="song" style="font-size:{36 if se else 42}px;line-height:1.2">先歇一会儿</div><div style="font-size:24px;line-height:1.4;margin-top:{4 if se else 8}px">停在：推墙俯卧撑，还剩 28 秒</div></div><div class="f"></div>
{btn("b1","接着练","play",80 if se else 88)}{btn("b2","今天就练到这",h=64 if se else 68,st=f"margin-top:{14 if se else 18}px")}{btn("b3","身体不舒服","sad",64 if se else 68,f"margin-top:{12 if se else 14}px")}</div>'''

def opt(t, on, h, st=""): return f'<div class="r" style="height:{h}px;padding:0 22px;justify-content:{"space-between"};font-size:28px;font-weight:600;border-radius:22px;{f"background:{JI};color:#fff;box-shadow:inset 0 0 0 4px {JI},inset 0 0 0 5.5px rgba(255,255,255,.5)" if on else f"background:{PAPER};border:2.5px solid {V5.LINE}"};{st}">{t}{ic("yes",30,"#fff") if on else ""}</div>'
def ask(n, title, opts, last, se):
    return f'<div class="px f c" style="padding-top:{2 if se else 8}px">{topbar(f"第 {n} 问，共 3 问",n-1,3,None)}{h1(title,36,f"margin:{8 if se else 22}px 0 {12 if se else 24}px")}{opts}<div class="f"></div>{btn("b1",last,h=78 if se else 84)}</div>'
def q1(se=False):
    h = 82 if se else 92; return ask(1, "今天练得累不累？", f'<div class="c" style="gap:{11 if se else 14}px">{opt("轻松",0,h)}{opt("适中",1,h)}{opt("偏难",0,h)}{opt("太难",0,h)}</div>', "下一步", se)
def q2(se=False):
    h = 82 if se else 92; g = 11 if se else 14; tw = lambda a, b: f'<div class="r" style="gap:12px">{opt(a,0,h,"flex:1")}{opt(b,0,h,"flex:1")}</div>'
    return ask(2, "有没有哪里不舒服？", f'<div class="c" style="gap:{g}px">{opt("没有",1,h)}{tw("膝盖","腰")}{tw("肩膀","头晕")}{opt("其他地方",0,h)}</div>', "下一步", se)
def q3(se=False):
    h = 88 if se else 100; return ask(3, "今天做了多少？", f'<div class="c" style="gap:{12 if se else 16}px">{opt("全部做完",1,h)}{opt("做了大半",0,h)}{opt("做了一点",0,h)}</div>', "完成", se)
def seal(s=52): return f'<svg width="{s}" height="{s}" viewBox="0 0 60 60" style="flex:none"><path d="M3,5 L20,3 L41,4 L57,3 L58,22 L56,40 L57,57 L38,56 L19,58 L4,56 L2,39 L4,21Z" fill="{SHI}"/><g fill="#FFFBEA" font-family="Songti SC" font-weight="900" font-size="25" text-anchor="middle"><text x="30" y="27.500">硬</text><text x="30" y="52.500">朗</text></g></svg>'
def done(se=False):
    W, H = (300, 270) if se else (337, 400)
    return f'''<div class="px f c tc" style="padding-top:{6 if se else 14}px"><div class="song" style="font-size:{38 if se else 44}px;line-height:1.2">今天练完了</div><div style="font-size:25px;margin-top:{2 if se else 6}px">歇一歇，喝口水</div>
<div class="plate" style="border-width:8px;border-radius:30px;margin:{10 if se else 20}px auto 0;width:{W+16}px;overflow:hidden;position:relative;text-align:left"><div style="height:{H-0}px">{f'<svg width="{W}" height="{H}" viewBox="0 0 {W} {H}">{alldefs(1.1)}{mountains(W,H,6)}{fleck(0,0,W,H,.5)}</svg>'}</div>
<div style="position:absolute;left:14px;top:{H-50}px;background:{PAPER};border-radius:10px;font-size:22px;font-weight:600;line-height:36px;padding:0 11px">今天这重山</div>
<div class="r sp" style="height:{60 if se else 72}px;padding:0 14px 0 16px"><div class="r" style="gap:12px;align-items:baseline"><span class="song" style="font-size:30px">一月</span><span class="w" style="font-size:25px">练过 6 次</span></div>{seal(44 if se else 50)}</div></div>
<div class="f"></div><div class="r" style="justify-content:center;gap:8px;font-size:24px;margin-bottom:{10 if se else 16}px">{ic("yes",26,PINE)}已经记好了</div>{btn("b1","好的",h=78 if se else 84)}</div>'''
TR = {1, 5, 8, 12, 19, 22}
def peak(d, today, s):
    c, l = (SHI, "#E08A62") if today else (PINE, "#6E9A8E")
    return f'<svg width="{s}" height="{s}" viewBox="0 0 48 48"><path d="M2,45 L20,7 Q24,1 28,7 L46,45 Q24,49 2,45Z" fill="{c}"/><path d="M24,3.500 Q26.500,3.500 28,7 L46,45 L38,46 L31,31 L33,26 L25,14Z" fill="{l}" opacity=".55"/><text x="24" y="39" text-anchor="middle" font-size="21" font-weight="600" fill="#fff">{d}</text></svg>'
def calendar(se=False):
    H = 104 if se else 206; ch = 41 if se else 51
    cells = "".join(f'<div style="font-size:20px;line-height:{26 if se else 32}px" class="soft">{d}</div>' for d in V5.DAYS) + "<div></div>"*4
    for d in range(1, 32): cells += f'<div class="r" style="height:{ch}px;justify-content:center;font-size:22px;{"" if d<=22 else f"color:{SOFT}"}">{peak(d, d==22, 41 if se else 49) if d in TR else d}</div>'
    nv = lambda t, a, b: f'<div class="b" style="height:52px;width:104px;border:2.5px solid {JI};background:{PAPER};color:{JI};font-size:21px;border-radius:17px;gap:2px">{ic("back",20) if a else ""}{t}{ic("next",20) if b else ""}</div>'
    return f'''<div class="px f c" style="padding-top:{2 if se else 8}px"><div class="r sp">{back()}<div class="r" style="font-size:25px;font-weight:600">练过 6 次</div></div>
<div class="plate" style="margin-top:{8 if se else 14}px;height:{H}px;overflow:hidden;flex:none"><svg width="100%" height="100%" viewBox="0 0 345 {H-8}" preserveAspectRatio="xMidYMid slice">{alldefs(1.1)}{mountains(345,H-8,6)}</svg></div>
<div class="r sp" style="margin-top:{8 if se else 14}px">{nv("上月",1,0)}<div class="song" style="font-size:32px">一月</div>{nv("下月",0,1)}</div>
<div class="tc" style="display:grid;grid-template-columns:repeat(7,1fr);margin:{4 if se else 10}px -8px 0">{cells}</div><div class="f"></div>{btn("b2","看动作示范视频","play",60 if se else 66)}</div>'''
def bust(who, bg="#DDE8EA"): return svgbox(rect(-300,-100,1200,900,bg)+ease(who).replace("<!--near-->",""), "92 119 226 146", "", "xMidYMin slice")
def pick(se=False):
    h = 102 if se else 128; t = ""
    for w in ORDER:
        on = w == ME
        t += f'<div style="position:relative;height:{h}px;border-radius:22px;overflow:hidden;{f"box-shadow:0 0 0 6px {JI}" if on else "box-shadow:0 0 0 1.5px #C6D3D6"}">{bust(w, SUN if on else "#DDE8EA")}' + (f'<div class="r" style="position:absolute;right:8px;top:8px;width:38px;height:38px;border-radius:19px;background:{JI};justify-content:center">{ic("yes",24,"#fff")}</div>' if on else "") + '</div>'
    return f'''<div class="px f c" style="padding-top:{4 if se else 10}px">{h1("选一位陪您练",36)}<div style="font-size:22px;margin-top:2px">以后在“设置”里可以换</div><div style="display:grid;grid-template-columns:1fr 1fr;gap:{11 if se else 14}px;margin-top:{10 if se else 16}px">{t}</div><div class="f"></div>{btn("b1","就选这位",h=74 if se else 82)}</div>'''
def settings(se=False):
    av = f'<div style="width:62px;height:62px;border-radius:18px;overflow:hidden;flex:none">{svgbox(rect(-300,-100,1200,900,SUN)+ease(ME), "142 122 134 134","","xMidYMid slice")}</div>'
    ib = lambda n: f'<div class="r" style="width:62px;height:62px;border-radius:18px;background:{SKY};color:{JI};justify-content:center;flex:none">{ic(n,32)}</div>'
    row = lambda i, t, v, last=0: f'<div class="r" style="gap:15px;height:{94 if se else 104}px;padding:0 12px 0 14px;{"" if last else f"border-bottom:2px solid {LINE}"}">{i}<div class="f"><div class="w" style="font-size:25px;line-height:1.3">{t}</div><div class="soft" style="font-size:21px;line-height:1.35">{v}</div></div>{ic("next",26,JI)}</div>'
    return f'''<div class="px f c" style="padding-top:{2 if se else 8}px">{back("回首页")}{h1("设置",38,f"margin:{6 if se else 16}px 0 {6 if se else 14}px")}<div class="plate" style="overflow:hidden;border-width:3px">{row(av,"陪您练的人","齐耳短发")}{row(ib("sound"),"怎么叫您","只说“您”")}{row(ib("bell"),"提醒","周二和周五，9 点")}{row(ib("pic"),"动作图","现在显示")}{row(ib("fam"),"家人","张敏能看哪天练过",1)}</div><div class="f"></div>{"" if se else f'<div class="soft tc" style="font-size:21px;margin-bottom:10px">改了马上生效，不用再保存</div>'}</div>'''
def strip(k, days, unk=(), s=33, fs=16): return V5.strip(k, days, unk, 4, s, fs)
def consent(se=False):
    li = lambda t, k: f'<div class="r" style="gap:12px;font-size:24px;line-height:1.35;margin-top:{10 if se else 16}px">{ic(k,28,JI if k=="lock" else PINE)}{t}</div>'
    return f'''<div class="px f c" style="padding-top:{8 if se else 24}px">{h1("张敏想看您<br>哪天练过",38)}<div style="font-size:23px;margin-top:{12 if se else 26}px">张敏的手机上会这样显示：</div>
<div class="plate" style="padding:{14 if se else 20}px 14px;margin-top:12px"><div class="r sp" style="margin-bottom:{12 if se else 18}px;padding:0 2px"><div class="r w" style="gap:11px;font-size:25px">{mark("circle",44,"王")}王秀兰</div><div class="w" style="font-size:24px">这周 1 次</div></div>{strip("circle",[1],(),41,21)}</div>
<div style="margin-top:{8 if se else 18}px">{li("哪里不舒服，不给张敏看","lock")}{li("您随时可以停","yes")}</div><div class="f"></div>{btn("b1","同意",h=78 if se else 84)}{btn("b2","先不用",h=64 if se else 68,st=f"margin-top:{14 if se else 18}px")}</div>'''

# ---------- family side: 17 pt body, same enamel parts ----------
def nav(t, r=""): return f'<div class="r sp" style="height:46px;color:{JI};flex:none"><div class="r w" style="gap:3px;font-size:18px;margin-left:-7px">{ic("back",24)}{t}</div><div class="soft" style="font-size:16px">{r}</div></div>'
def child(se=False):
    fld = lambda lab, v: f'<div style="margin-top:16px"><div class="soft" style="font-size:16px;margin-bottom:6px">{lab}</div><div class="r" style="height:54px;border:2px solid {V5.LINE};border-radius:16px;background:{PAPER};padding:0 16px;font-size:20px">{v}</div></div>'
    def o(t, d, on, last=False):
        dot = f'<div class="r" style="width:26px;height:26px;border-radius:13px;justify-content:center;flex:none;{f"background:{JI}" if on else f"border:2px solid {V5.LINE}"}">{ic("yes",17,"#fff",3) if on else ""}</div>'
        return f'<div class="r" style="gap:13px;min-height:62px;padding:8px 16px;{"" if last else f"border-bottom:1.5px solid {LINE}"}">{dot}<div class="f"><div class="{"w" if on else ""}" style="font-size:19px;line-height:1.3">{t}</div><div class="soft" style="font-size:15px;line-height:1.35">{d}</div></div></div>'
    return f'''<div class="px f c">{nav("返回","第 1 步，共 2 步")}{h1("添加长辈",32,"margin-top:6px")}{fld("名字","王秀兰")}{fld("我叫TA","妈妈")}<div class="r sp" style="margin-top:22px"><div class="w" style="font-size:19px">App 怎么叫妈妈</div><div class="r w" style="gap:6px;color:{JI};font-size:17px">{ic("sound",22)}听一听</div></div>
<div class="card" style="margin-top:9px;overflow:hidden">{o("只说“您”","“上午好。这周练过 1 次。”",1)}{o("王老师","“王老师，上午好。”",0)}{o("秀兰","“秀兰，上午好。”",0)}{o("自己写一个","比如街坊平时怎么叫",0,True)}</div>
<div class="soft" style="font-size:16px;margin-top:11px;line-height:1.45">不确定就不用改。妈妈在自己手机上随时能换。</div><div class="f"></div>{btn("b1","下一步",h=60,st="font-size:21px;border-radius:19px")}</div>'''
def invite(se=False):
    return f'''<div class="px f c">{nav("返回","第 2 步，共 2 步")}{h1("接上妈妈的手机",32,"margin-top:6px")}<div class="soft" style="font-size:18px;line-height:1.5;margin-top:5px">打开妈妈手机的相机，对准这个码。</div>
<div class="plate c" style="margin-top:22px;border-width:9px;border-radius:38px;padding:24px 0 18px;align-items:center;box-shadow:inset 0 0 0 5px {PAPER},inset 0 0 0 6.500px {JI},0 6px 14px -8px rgba(20,36,66,.5)">{qr(226)}<div class="soft" style="font-size:16px;margin-top:14px">扫不了，就在妈妈的 App 里输入</div><div class="din" style="font-size:44px;letter-spacing:3px;line-height:1.2;color:{JI}">482 916</div></div>
<div class="r" style="gap:14px;margin-top:22px;padding:0 4px"><svg width="30" height="30" viewBox="0 0 26 26" style="flex:none"><circle cx="13" cy="13" r="10.5" fill="none" stroke="{SKY2}" stroke-width="4"/><path d="M13,2.5 A10.5,10.5 0 0 1 23.5,13" fill="none" stroke="{JI}" stroke-width="4" stroke-linecap="round"/></svg><div style="font-size:17px;line-height:1.45"><span class="w">正在等妈妈点“同意”</span><br><span class="soft">这个码 10 分钟内有效</span></div></div><div class="f"></div>{btn("b2","不在身边，发链接过去","link",58,"font-size:19px;border-radius:19px")}</div>'''
def erow(k, ch, rel, last, right, days, unk=(), first=False):
    return f'<div style="padding:16px 16px 17px;{"" if first else f"border-top:1.5px solid {LINE}"}"><div class="r" style="gap:13px;margin-bottom:13px">{mark(k,46,ch)}<div class="f"><div class="w" style="font-size:21px;line-height:1.25">{rel}</div><div class="soft" style="font-size:16px;margin-top:1px">{last}</div></div><div class="r w" style="gap:4px;font-size:21px">{right}{ic("next",18,V5.LINE)}</div></div>{strip(k,days,unk)}</div>'
def family(se=False):
    return f'''<div class="px f c"><div class="r sp" style="height:46px;flex:none"><div class="r w" style="gap:5px;font-size:18px">我们家{ic("down",18)}</div><div class="r" style="gap:20px">{ic("plus",25,JI)}{ic("gear",25,JI)}</div></div>
<div class="plate" style="height:118px;overflow:hidden;position:relative;flex:none;margin-top:4px"><svg width="100%" height="100%" viewBox="0 18 345 110" preserveAspectRatio="xMidYMid slice">{alldefs(1.1)}{mountains(345,230,5,True,False)}</svg></div>
<div class="w" style="font-size:28px;line-height:1.28;margin-top:14px">这周，三位长辈都练过了</div><div class="soft" style="font-size:16px;margin:4px 0 14px">1 月 22 日，周五，10:08 更新</div>
<div class="card">{erow("circle","王","妈妈","今天练过","2 次",[1,4],first=True)}{erow("square","张","爸爸","周三练过","1 次",[2])}{erow("begonia","李","外婆","周二以后还没收到消息","1 次",[0],[2,3,4])}</div><div class="f"></div>
<div class="r soft" style="gap:10px;font-size:15px;line-height:1.45;padding:0 4px 4px">{ic("lock",22,SOFT,2.2)}<div>这里只有练没练。累不累、哪里不舒服，只留在长辈自己的手机上。</div></div></div>'''
def detail(se=False):
    col, vals, wk = V5.P6["circle"], [2,1,2,2,2,2,1,2], ["11/30","","12/14","","12/28","","1/11","本周"]; X = lambda i: 58+i*34
    bars = "".join(f'<path d="M{X(i)-11},98 V{98-v*36+5} q0,-5 5,-5 h12 q5,0 5,5 V98Z" fill="{col}"/>' for i, v in enumerate(vals)); xl = "".join(f'<text x="{X(i)}" y="118" text-anchor="middle">{t}</text>' for i, t in enumerate(wk))
    chart = f'<svg width="317" height="122" viewBox="0 0 317 122" font-size="13" fill="{SOFT}">{bars}<path d="M40,98.800 H317" stroke="{V5.LINE}" stroke-width="1.500"/><path d="M40,26 H317" stroke="{SOFT}" stroke-width="1.500" stroke-dasharray="5 5"/><text x="0" y="31">2 次</text><text x="0" y="67">1 次</text>{xl}</svg>'
    cells = "".join(f'<div style="height:32px;font-size:14px;line-height:28px" class="soft">{d}</div>' for d in V5.DAYS) + "<div></div>"*4
    for d in range(1, 32): cells += '<div class="r" style="height:39px;justify-content:center">' + (mark("circle", 34, d, 20) if d in TR else f'<span style="font-size:16px;color:{INK if d<=22 else SOFT}">{d}</span>') + '</div>'
    return f'''<div class="px f c">{nav("我们家")}<div class="r" style="gap:14px;margin-top:4px">{mark("circle",60,"王")}<div class="f"><div class="w" style="font-size:28px;line-height:1.2">妈妈</div><div class="soft" style="font-size:16px;margin-top:3px">今天练过</div></div>{btn("b1","打电话","phone",54,"width:128px;font-size:18px;border-radius:18px;gap:6px")}</div>
<div class="card" style="padding:18px 14px 14px 18px;margin-top:24px"><div class="r sp" style="align-items:baseline"><div class="w" style="font-size:21px">这周练过 2 次</div><div class="soft" style="font-size:15px">虚线是每周目标</div></div><div style="margin-top:4px">{chart}</div></div>
<div class="card" style="padding:18px 14px 12px;margin-top:16px"><div class="r sp" style="padding:0 4px 8px"><div class="w" style="font-size:21px">一月，练过 6 次</div><div class="r" style="gap:18px">{ic("back",22,JI)}{ic("next",22,"#A9B4C3")}</div></div><div style="display:grid;grid-template-columns:repeat(7,1fr);text-align:center">{cells}</div></div><div class="f"></div></div>'''

WARM = SKY
SCREENS = [("01_add_elder",child,"9:18",CI,"添加长辈","子女填两项"), ("02_invite_qr",invite,"9:20",CI,"扫码邀请","接上长辈的手机"), ("03_consent",consent,"9:21",CI,"长辈同意","先看清家人会看到什么"), ("04_character_pick",pick,"9:22",CI,"选人物","八位，随时能换"),
 ("05_home",home,"9:41",CI,"长辈首页","一个大按钮：开始练"), ("06_safety_place",place,"9:42",CI,"场地检查","三样东西，不计时"), ("07_safety_body",body,"9:43",CI,"身体检查","不舒服就不练"),
 ("08_rest_120",rest120,"9:43",CI,"休息和 120","最急的事放最上面"), ("09_prepare",prepare,"9:44",APR,"准备","四种马上停的情况"), ("10_warmup",warmup,"9:45",SKY,"热身","五个小动作"), ("11_workout",workout,"9:49",SKY,"跟练","两张图，一个大倒计时"), ("12_transition",transition,"9:50",APR,"换动作","先看下一个怎么站"), ("13_pause",pause,"9:49",CI,"暂停","画里的人也坐下歇着"), ("14_checkin_1",q1,"10:02",CI,"打卡第 1 问","累不累"),
 ("15_checkin_2",q2,"10:02",CI,"打卡第 2 问","哪里不舒服"), ("16_checkin_3",q3,"10:03",CI,"打卡第 3 问","做了多少"), ("17_done",done,"10:03",CI,"练完","添一重山"), ("18_calendar",calendar,"10:04",CI,"练习日历","练过的日子是一座山"), ("19_settings",settings,"10:05",CI,"设置","人物、称呼、提醒、家人"), ("20_family_overview",family,"10:08",CI,"家人总览","第一句就是答案"), ("21_elder_detail",detail,"10:08",CI,"长辈详情","只看练没练")]
BG = "#E4E9EA"
def page(name, body_, w, h, k=2, bg=BG, out=None):
    p = os.path.join(TMP, name+".html"); open(p, "w").write(f'<!doctype html><meta charset="utf-8"><style>{CSS}body{{background:{bg};width:{w}px;height:{h}px;overflow:hidden}}</style>{body_}'); return (p, out or os.path.join(OUT, name+".png"), w, h, k)
if __name__ == "__main__":
    a = sys.argv[1:]
    J = [page(n, f'<div style="display:grid;place-items:center;height:958px">{phone(f(),t,b)}</div>', 499, 958, 3) for n, f, t, b, *_ in SCREENS if not a or any(x in n for x in a)]
    shot(J, 4)
