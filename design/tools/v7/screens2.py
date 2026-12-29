#!/usr/bin/env python3
"""Round 7 key screens. python3 tools/v7/screens2.py"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, os.path.join(os.path.dirname(HERE), "v3")]
from art2 import *
from art2 import _id
from shot import shot
OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "mockups"); TMP = os.path.join(HERE, "html"); os.makedirs(TMP, exist_ok=True)
CSS = f'''@font-face{{font-family:"SFR";src:url("file:///System/Library/Fonts/SFNS.ttf")}}@font-face{{font-family:"NY";src:url("file:///System/Library/Fonts/NewYork.ttf");font-weight:400 1000}}
*{{box-sizing:border-box;margin:0;padding:0}}body{{font-family:"PingFang SC";color:{INK};-webkit-font-smoothing:antialiased}}svg{{display:block}}
.song{{font-family:"Songti SC";font-weight:900}}.ny{{font-family:"NY";font-weight:700;font-feature-settings:"lnum","tnum"}}
.phone{{position:relative;background:#10201F;box-shadow:0 0 0 1.5px #7C8F8A,0 26px 50px -20px rgba(15,42,43,.5)}}.scr{{position:relative;overflow:hidden}}.abs{{position:absolute}}
.sb{{position:absolute;left:0;right:0;top:0;z-index:8;display:flex;justify-content:space-between;align-items:center;font:600 17px "SFR";height:59px;padding:8px 30px 0 46px}}
.isl{{position:absolute;left:50%;top:11px;width:122px;height:36px;margin-left:-61px;border-radius:20px;background:#000;z-index:9}}
.bar{{position:absolute;left:50%;bottom:8px;width:136px;height:5px;margin-left:-68px;border-radius:3px;background:{INK};z-index:9}}
.b{{position:absolute;display:flex;align-items:center;justify-content:center;gap:10px;font-weight:600;border-radius:18px}}
.b1{{background:{PINE};color:#fff;box-shadow:inset 0 -5px 0 #0E2A28}}.b2{{background:{CARD};color:{PINE};border:2px solid {PINE}}}.tc{{left:0;right:0;text-align:center}}'''
ICON = {"pause":'<path d="M7,4 h4 v16 h-4.6z M14,4 h4 l-.5,16 h-3.5z" fill="currentColor" stroke="none"/>',"skip":'<path d="M5,4.5 L15.5,12 L5,19.5Z" fill="currentColor" stroke="none"/><path d="M19,5 V19"/>',
        "cal":'<path d="M4,6 H20 V20 H4Z M4,10.5 H20 M8.5,3.5 V7.5 M15.5,3.5 V7.5"/><path d="M7.5,17.5 L11,13 L13,15.3 L14.3,14 L16.8,17.5Z" fill="currentColor" stroke="none"/>',"gear":'<path d="M4,7.5 H12 M17,7.5 H20 M4,16.5 H7 M12,16.5 H20"/><path d="M14.5,4.8 V10.2 M9.5,13.8 V19.2" stroke-width="3.6"/>',
        "yes":'<path d="M4,12.6 L10,18.4 L20.5,5.5" stroke-width="3.4"/>'}
def ic(n, s=26): return f'<svg width="{s}" height="{s}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="square" stroke-linejoin="miter" style="flex:none">{ICON[n]}</svg>'
def phone(html, t, bg=MIST, se=False):
    w, h = (375,667) if se else (393,852); r, p = (0,0) if se else (54,9)
    g = f'<svg width="76" height="15" viewBox="0 0 76 15" fill="{INK}"><rect y="9" width="3.4" height="5" rx="1"/><rect x="5" y="6.5" width="3.4" height="7.5" rx="1"/><rect x="10" y="3.8" width="3.4" height="10.2" rx="1"/><rect x="15" y="1" width="3.4" height="13" rx="1"/><path d="M34,3 C38,3 41,4.500 43.500,7 L41.800,8.800 C39.500,6.600 37,5.600 34,5.600 S28.500,6.600 26.200,8.800 L24.500,7 C27,4.500 30,3 34,3Z M34,8 C36,8 38,8.900 39.400,10.300 L34,15 L28.600,10.300 C30,8.900 32,8 34,8Z"/><rect x="50" y="1.500" width="22" height="12" rx="3.500" fill="none" stroke="{INK}" stroke-width="1.200"/><rect x="52" y="3.500" width="16" height="8" rx="2"/></svg>'
    top = f'<div class="sb"><span>{t}</span>{g}</div><div class="isl"></div><div class="bar"></div>' if not se else f'<div class="sb" style="height:20px;padding:0 8px;font-size:12px"><span>{t}</span><span>100%</span></div>'
    return f'<div class="phone" style="width:{w+2*p}px;padding:{p}px;border-radius:{r+p}px"><div class="scr" style="width:{w}px;height:{h}px;border-radius:{r}px;background:{bg}">{top}{html}</div></div>'
def seal(s=52):
    """Name seal: a cut square, not a badge."""
    return f'<svg width="{s}" height="{s}" viewBox="0 0 60 60"><path d="M3,5 L20,3 L41,4 L57,3 L58,22 L56,40 L57,57 L38,56 L19,58 L4,56 L2,39 L4,21Z" fill="{SHI}"/><g fill="#FFFBEA" font-family="Songti SC" font-weight="900" font-size="25" text-anchor="middle"><text x="30" y="27.500">硬</text><text x="30" y="52.500">朗</text></g></svg>'

def room(who, mode, n, lit):
    """One room drawn twice, in shade and in light. The light version shows only inside the window beam."""
    W1, W2, F1, F2 = ("#BFD0C8","#B2C6BD","#7F9B93","#65837B") if not lit else ("#F6E5B4","#E6CC8C","#E2BC74","#C79A54"); m = "lit" if lit else "base"
    s = rect(-200,-300,1100,1025,W1) + rect(-200,-300,262,1025,W2) + rect(-200,725,1100,400,F1) + fill("M62,706 H900 V725 H62Z M-200,706 H62 V725 H-200Z", F2)
    r = random.Random(5)
    s += "".join(cut((x,y),(x+r.uniform(90,220),y+r.uniform(-2,2)),2.2,1,F2,.75) for x,y in [(r.uniform(-60,600),725+12+i*11) for i in range(9)])
    s += "".join(cut((x,y),(x+r.uniform(3,8),y+r.uniform(14,34)),1.8,1,W2,.8) for x,y in [(r.uniform(70,620),r.uniform(175,690)) for _ in range(46)])
    # window with this month's mountains outside
    fr, fd = ("#F1F2EA","#8FA79F") if not lit else ("#FFFBEA","#D9B56C")
    s += rect(402,124,260,272,fd) + f'<svg x="412" y="132" width="252" height="254" viewBox="0 0 252 254">{mountains(252,254,n,True,False)}</svg>' + fill("M396,118 H680 V132 H412 V386 H680 V400 H396Z", fr) + rect(532,128,9,262,fr) + fill("M386,398 H690 V412 H390Z", fr) + rect(390,412,300,5,fd)
    # shadow of the chair and figure on the wall, small lived-in things
    s += fill("M66,300 h26 l-6,12 v60 h-14 v-60z", W2)                                       # hook and cloth bag
    s += part("M74,318 C70,350 60,392 62,430 C80,440 104,438 116,428 C116,392 106,350 100,318Z", (("#D9DDCE","#A9B5A6") if not lit else ("#FFF4D2","#DDBD7C")), 6, -4, cut((80,340),(76,420),2.6,3,"#A9B5A6" if not lit else "#DDBD7C")+cut((94,345),(98,415),2.4,-3,"#A9B5A6" if not lit else "#DDBD7C")) + cut((74,320),(87,296),3,-2,"#7F9B93") + cut((100,320),(87,296),3,2,"#7F9B93")
    s += fill("M70,725 H520 L470,748 H40Z", "#4F6E67" if not lit else "#B98645", 'opacity=".55"') + chair(70, m)
    s += part("M66,548 C74,540 90,540 98,546 L104,640 C92,648 74,648 64,642Z", (("#E3E6DA","#A9B8AE") if not lit else ("#FFF8E2","#E0C184")), 5, -3, cut((68,626),(102,625),3,1,SHI)+cut((68,634),(102,633),2,1,SHI))   # towel with a red stripe over the chair back
    s += sit(who, m, 212)
    s += table(500, 470, 260, m) + cup(520, 470, m, .92) + narcissus(620, 470, m)
    s += f'<g transform="translate(572 738) scale(.9)">{dumbbell((0,8),False,m)}</g>'
    return s
def beam():
    """Two rows of slanted panes, the same angle everywhere in the app at this hour."""
    q = lambda u, v: (330+u*262 - v*150, 118+v*700)
    P4 = lambda u0,v0,u1,v1: "M"+"L".join(f(p) for p in (q(u0,v0),q(u1,v0),q(u1,v1),q(u0,v1)))+"Z"
    return "".join(P4(a,v0,b,v1) for a,b in ((-.92,-.48),(-.42,.05),(.11,.215)) for v0,v1 in ((.075,.42),(.45,.98)))
def scene(who, w, h, sc=.62, oy=54, n=5, ox=6):
    i = next(_id)
    return (f'<svg class="abs" style="left:0;top:0" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{defs(1.1)}<clipPath id="bm{i}"><path d="{beam()}"/></clipPath><g transform="translate({ox} {oy}) scale({sc})">{room(who,"base",n,False)}'
            f'<g clip-path="url(#bm{i})">{room(who,"lit",n,True)}</g></g></svg>')
def home(who="min", se=False):
    w, hs = (375, 424) if se else (393, 560)
    return (scene(who, w, hs, .50 if se else .62, 36 if se else 66, 5, 20 if se else 4)
      + f'<div class="abs song" style="left:24px;top:{30 if se else 72}px;font-size:{36 if se else 44}px;line-height:1.2;letter-spacing:.02em">上午好</div><div class="abs" style="left:26px;top:{76 if se else 128}px;font-size:22px">1 月 22 日，星期五</div>'
      + f'<div class="b b2" style="right:20px;top:{28 if se else 72}px;width:104px;height:56px;font-size:22px;border-color:transparent">{ic("gear",24)}设置</div>'
      + (f'<div class="abs tc" style="top:{431 if se else 577}px;font-size:24px;font-weight:600">这周练过 1 次</div>')
      + f'<div class="b b1" style="left:20px;right:20px;top:{472 if se else 622}px;height:{94 if se else 108}px;flex-direction:column;gap:0"><span style="font-size:38px;line-height:48px">开始练</span><span style="font-size:22px;font-weight:500;line-height:30px">18 分钟，跟着做</span></div>'
      + f'<div class="b b2" style="left:20px;right:20px;top:{576 if se else 744}px;height:{66 if se else 66}px;font-size:26px">{ic("cal",28)}练习日历</div>')
GHOST = '<filter id="ghost" x="-10%" y="-10%" width="120%" height="120%"><feFlood flood-color="#9DB7AE"/><feComposite in2="SourceAlpha" operator="in"/></filter>'
def pushscene(w, h, sc, ox, oy, who="min", th=22, ghost=True):
    s = f'<svg class="abs" style="left:0;top:0" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{defs(1.1)}<defs>{GHOST}</defs><g transform="translate({ox} {oy}) scale({sc})">'
    r = random.Random(8); s += rect(-300,-300,1500,1025,"#C9D7D0") + rect(-300,725,1500,300,"#8FA9A1") + rect(-300,712,1500,13,"#A9BFB7")
    s += fill("M-260,-300 H250 L-60,725 H-570Z M300,-300 H560 L250,725 H-10Z", "#DCE5DD") + fill("M-10,725 H250 L190,1000 H-70Z M-570,725 H-60 L-120,1000 H-600Z", "#A6BCB2")
    s += "".join(cut((x,y),(x+4,y+r.uniform(14,30)),1.8,1,"#B3C6BE",.9) for x,y in [(r.uniform(40,650),r.uniform(-60,680)) for _ in range(34)])
    s += rect(664,-300,600,1025,"#A9C0B7") + rect(664,-300,9,1025,"#F6E5B4") + rect(673,-300,7,1025,"#8FA9A1") + "".join(cut((x0,y),(x0+r.uniform(-3,3),y+r.uniform(26,60)),3,1.5,"#8FA9A1",.9) for y in range(-60,700,30) for x0 in [r.uniform(700,870)])
    s += fill("M330,725 H560 L470,752 H230Z", "#5E7D75", 'opacity=".7"')
    if ghost: s += f'<g filter="url(#ghost)">{push(12, who)}</g>'
    s += push(th, who)
    if ghost: s += f'<g transform="translate(4 16)">{fill("M392,118 C430,98 470,100 505,116 L509,103 L541,137 L496,146 L500,131 C466,116 430,114 392,118Z", SHI)}</g>'
    return s + '</g></svg>'
def workout(who="min", se=False):
    w, hs = (375, 268) if se else (393, 412)
    seg = "".join(f'<i style="display:block;width:{23 if i!=1 else 32}px;height:{10 if i==1 else 6}px;background:{PINE if i<2 else "#8FA9A1"}"></i>' for i in range(6))
    y = (lambda a, b: b if se else a)
    return ((pushscene(w, hs, .285, 112, 54, who) if se else pushscene(w, hs, .462, 6, 63, who))
      + f'<div class="abs" style="left:20px;top:{y(68,26)}px;font-size:22px;font-weight:600">第 1 轮，第 2 个</div><div class="abs" style="left:20px;top:{y(104,60)}px;display:flex;gap:5px;align-items:center;height:10px">{seg}</div>'
      + f'<div class="b b2" style="right:16px;top:{y(64,24)}px;width:92px;height:52px;font-size:22px;border-color:transparent">隐藏图</div>'
      + f'<div class="abs tc" style="top:{y(420,272)}px;font-size:{y(54,46)}px;line-height:{y(68,54)}px;font-weight:600">推墙俯卧撑</div>'
      + f'<div class="abs tc ny" style="top:{y(478,316)}px;font-size:{y(164,118)}px;line-height:{y(172,130)}px;color:{PINE}">28</div>'
      + f'<div class="abs tc" style="top:{y(648,444)}px;font-size:{y(29,27)}px;font-weight:600">身体挺直，慢慢推</div><div class="abs tc" style="top:{y(692,484)}px;font-size:23px;color:{SOFT}">下一个：单手划船</div>'
      + f'<div class="b b1" style="left:16px;top:{y(738,530)}px;width:{y(218,206)}px;height:{y(80,78)}px;font-size:32px;gap:12px">{ic("pause",30)}暂停</div><div class="b b2" style="right:16px;top:{y(738,530)}px;width:{y(131,125)}px;height:{y(80,78)}px;font-size:27px">{ic("skip",26)}跳过</div>')
def printsheet(W, H, n=6, extra=""):
    """The month as a hand-pulled print: paper margin, plate, seal."""
    m = 14; iw, ih = W-2*m, H-m-70
    return (f'<div class="abs" style="left:{(393-W)/2 if W<380 else 0}px;width:{W}px;height:{H}px;background:#FCFBF4;box-shadow:0 1px 0 #fff inset,0 14px 26px -14px rgba(18,48,46,.45),0 0 0 1px #D5DED7;{extra}">'
            f'<svg class="abs" style="left:{m}px;top:{m}px" width="{iw}" height="{ih}" viewBox="0 0 {iw} {ih}">{defs(1.1)}{mountains(iw,ih,n)}{fleck(0,0,iw,ih,.55)}</svg>')
def done(who="min", se=False):
    y = (lambda a, b: b if se else a); W, H = y(333,301), y(482,356)
    m = 14; ih = H-m-70
    return (f'<div class="abs tc song" style="top:{y(72,28)}px;font-size:{y(44,36)}px;line-height:1.25;letter-spacing:.02em">今天练完了</div><div class="abs tc" style="top:{y(134,78)}px;font-size:24px;color:{SOFT}">歇一歇，喝口水</div>'
      + printsheet(W, H, 6, f'top:{y(184,120)}px;left:{y(30,37)}px')
      + f'<div class="abs" style="left:{m+14}px;top:{m+ih-50}px;background:#FCFBF4;color:{INK};font-size:21px;font-weight:600;line-height:34px;padding:0 10px">今天这重山</div>'
      + f'<div class="abs" style="left:{m+2}px;right:{m}px;top:{m+ih}px;height:70px;display:flex;align-items:center;justify-content:space-between"><div style="display:flex;align-items:baseline;gap:12px"><span class="song" style="font-size:30px">一月</span><span style="font-size:24px;font-weight:600">练过 6 次</span></div>{seal(48)}</div></div>'
      + f'<div class="abs tc" style="top:{y(684,489)}px;font-size:23px;display:flex;align-items:center;justify-content:center;gap:8px;color:{INK}">{ic("yes",26)}已经记好了</div>'
      + f'<div class="b b1" style="left:20px;right:20px;top:{y(728,560)}px;height:{y(86,84)}px;font-size:32px">好的</div>')
def page(name, body, w, h, k=2, bg="#D3DDD7"):
    p = os.path.join(TMP, name+".html"); open(p, "w").write(f'<!doctype html><meta charset="utf-8"><style>{CSS}body{{background:{bg};width:{w}px;height:{h}px;overflow:hidden}}</style>{body}'); return (p, os.path.join(OUT, name+".png"), w, h, k)
def framed(html): return f'<div style="padding:44px">{html}</div>'
if __name__ == "__main__":
    J = [page("v2_home", framed(phone(home(),"9:41")), 499, 958, 3), page("v2_workout", framed(phone(workout(),"9:46")), 499, 958, 3), page("v2_checkin_done", framed(phone(done(),"10:02")), 499, 958, 3),
         page("v2_check_iphone_se", '<div style="display:flex;gap:30px;padding:30px">'+phone(home(se=True),"9:41",se=True)+phone(workout(se=True),"9:46",se=True)+phone(done(se=True),"10:02",se=True)+'</div>', 1245, 727, 1.6)]
    shot(J, 4)
