#!/usr/bin/env python3
"""Round 5 screens. python3 tools/v5/screens.py [name ...]"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); V3 = os.path.join(os.path.dirname(HERE), "v3"); sys.path[:0] = [HERE, V3]
from art import *
from art import _id
from shot import shot
ROOT = os.path.dirname(os.path.dirname(HERE)); OUT = os.path.join(ROOT, "mockups"); TMP = os.path.join(HERE, "html"); os.makedirs(TMP, exist_ok=True)

PAGE, SOFT, REST, LINE, HAIR, RED = "#F7F8F6", "#44516A", "#FFEDC2", "#6B788C", "#DDE4EC", "#9B1C1C"
P6 = dict(square="#204AB0", circle="#AA1758", begonia="#0F5828", diamond="#9A6417", hex="#2B1A51", leaf="#22808F")
S = {"square": '<rect x="4" y="4" width="40" height="40" rx="6"/>', "circle": '<circle cx="24" cy="24" r="22"/>',
     "begonia": '<path d="M24,10 A12.4,12.4 0 0 1 38,24 A12.4,12.4 0 0 1 24,38 A12.4,12.4 0 0 1 10,24 A12.4,12.4 0 0 1 24,10Z"/><circle cx="15.5" cy="15.5" r="12.5"/><circle cx="32.5" cy="15.5" r="12.5"/><circle cx="15.5" cy="32.5" r="12.5"/><circle cx="32.5" cy="32.5" r="12.5"/>',
     "diamond": '<rect x="7.5" y="7.5" width="33" height="33" rx="5" transform="rotate(45 24 24)"/>',
     "hex": '<path d="M13,4 H35 L46,24 L35,44 H13 L2,24Z" stroke-width="3" stroke-linejoin="round"/>',
     "leaf": '<path d="M4,4 H26 A18,18 0 0 1 44,22 V44 H22 A18,18 0 0 1 4,26Z"/>'}
def mark(k, size=18, ch="", fs=23):
    t = f'<text x="24" y="{24+fs*.36:.1f}" text-anchor="middle" font-size="{fs}" font-weight="600" fill="#fff" stroke="none">{ch}</text>' if ch else ""
    return f'<svg class="mk" width="{size}" height="{size}" viewBox="0 0 48 48"><g fill="{P6[k]}" stroke="{P6[k]}" stroke-width="0">{S[k]}</g>{t}</svg>'

# One icon family: 24 grid, 2.6 stroke, round ends, like the rim of the mug.
ICON = {"pause": '<path d="M8,5 V19 M16,5 V19" stroke-width="4"/>', "skip": '<path d="M6,5.5 L15,12 L6,18.5Z M19,5 V19"/>',
        "cal": '<rect x="3.5" y="5" width="17" height="15.5" rx="3"/><path d="M3.5,10 H20.5 M8,2.8 V6.5 M16,2.8 V6.5"/>',
        "gear": '<path d="M4,7 H11 M17,7 H20 M4,17 H7 M13,17 H20"/><circle cx="14" cy="7" r="2.8"/><circle cx="10" cy="17" r="2.8"/>',
        "yes": '<path d="M4.5,12.5 L10,18 L20,6.5" stroke-width="3.4"/>', "no": '<path d="M6,6 L18,18 M18,6 L6,18" stroke-width="3"/>',
        "phone": '<path d="M7.2,3.8 L10,8.3 L8.2,10.6 C9.3,12.9 11.1,14.7 13.4,15.8 L15.7,14 L20.2,16.8 C20,19 18.6,20.4 16.6,20.4 C9.6,19.8 4.2,14.4 3.6,7.4 C3.6,5.4 5,4 7.2,3.8Z"/>',
        "back": '<path d="M15,4.5 L7.5,12 L15,19.5"/>', "next": '<path d="M9,4.5 L16.5,12 L9,19.5"/>', "down": '<path d="M5.5,9 L12,15.5 L18.5,9"/>', "plus": '<path d="M12,4.5 V19.5 M4.5,12 H19.5"/>',
        "play": '<path d="M8,5 L19,12 L8,19Z" fill="currentColor"/>', "link": '<path d="M12,15 V3.5 M7.5,8 L12,3.5 L16.5,8 M5,12 V20.5 H19 V12"/>', "sound": '<path d="M4,9.5 V14.5 H8 L13,19 V5 L8,9.5Z M16.5,9 Q18.5,12 16.5,15 M19,6.5 Q22.5,12 19,17.5"/>',
        "lock": '<rect x="5" y="10.5" width="14" height="10" rx="2.5"/><path d="M8,10.5 V8 a4,4 0 0 1 8,0 V10.5"/>', "pic": '<rect x="3.5" y="5" width="17" height="14" rx="3"/><path d="M4,16.5 L9,11.5 L13,15.5 L15.5,13 L20,17"/>'}
def ic(n, s=26, c="currentColor", w=2.6): return f'<svg width="{s}" height="{s}" viewBox="0 0 24 24" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" style="flex:none;color:{c}">{ICON[n]}</svg>'

CSS = f'''@font-face{{font-family:"SFR";src:url("file:///System/Library/Fonts/SFNS.ttf")}}
*{{box-sizing:border-box;margin:0;padding:0}}body{{font-family:"PingFang SC";color:{INK};-webkit-font-smoothing:antialiased}}svg{{display:block}}.mk{{display:inline-block;flex:none}}
.phone{{position:relative;background:#1B2130;box-shadow:0 0 0 1.5px #8A94A6,0 22px 44px -18px rgba(22,33,58,.42)}}
.scr{{position:relative;overflow:hidden;display:flex;flex-direction:column}}
.sb{{flex:none;display:flex;justify-content:space-between;align-items:center;font:600 17px "SFR","PingFang SC"}}
.isl{{position:absolute;left:50%;top:11px;width:122px;height:36px;margin-left:-61px;border-radius:20px;background:#000;z-index:9}}
.bar{{position:absolute;left:50%;bottom:8px;width:136px;height:5px;margin-left:-68px;border-radius:3px;background:{INK};z-index:9}}
.b{{display:flex;align-items:center;justify-content:center;border-radius:22px;font-weight:600;gap:10px}}
.b1{{background:{COBALT};color:#fff;height:80px;font-size:30px}}.b2{{background:#fff;border:2.5px solid {COBALT};color:{COBALT};height:68px;font-size:26px}}
.din{{font-family:"DIN Alternate","PingFang SC";font-weight:700}}.f{{flex:1;min-height:0}}.r{{display:flex;align-items:center}}.c{{display:flex;flex-direction:column}}
.sp{{justify-content:space-between}}.px{{padding-left:24px;padding-right:24px}}.soft{{color:{SOFT}}}.w{{font-weight:600}}
.card{{background:#fff;border-radius:24px}}.fam{{padding-left:20px;padding-right:20px}}'''
def status(t, se):
    if se: return f'<div class="sb" style="height:20px;padding:0 8px;font-size:12px"><span>{t}</span><span>100%</span></div>'
    g = f'<svg width="76" height="15" viewBox="0 0 76 15" fill="{INK}"><rect x="0" y="9" width="3.4" height="5" rx="1"/><rect x="5" y="6.5" width="3.4" height="7.5" rx="1"/><rect x="10" y="3.8" width="3.4" height="10.2" rx="1"/><rect x="15" y="1" width="3.4" height="13" rx="1"/><path d="M25,5.4 a11,11 0 0 1 15,0 l-1.7,1.8 a8.4,8.4 0 0 0 -11.6,0Z M28,8.5 a6.7,6.7 0 0 1 9,0 l-1.8,1.8 a4,4 0 0 0 -5.4,0Z M32.5,14 l-1.8,-2 a2.6,2.6 0 0 1 3.6,0Z"/><rect x="47" y="1.5" width="23" height="12" rx="3.6" fill="none" stroke="{INK}" opacity=".45"/><rect x="49" y="3.5" width="19" height="8" rx="2"/><rect x="71.4" y="5.5" width="1.8" height="4" rx=".9" opacity=".5"/></svg>'
    return f'<div class="sb" style="height:59px;padding:8px 30px 0 46px"><span>{t}</span>{g}</div>'
def phone(html, t="9:41", bg=PAGE, se=False):
    w, h = (375, 667) if se else (393, 852); r, pad = (0, 0) if se else (54, 9)
    chrome = "" if se else '<div class="isl"></div><div class="bar"></div>'
    return (f'<div class="phone" style="width:{w+2*pad}px;padding:{pad}px;border-radius:{r+pad}px"><div class="scr" style="width:{w}px;height:{h}px;border-radius:{r}px;background:{bg}">'
            f'{status(t, se)}{chrome}{html}<div style="flex:none;height:{16 if se else 40}px"></div></div></div>')

def pine():
    fan = lambda x, y, r, c: f'<path d="M{x-r},{y} C{x-r*.9:.0f},{y-r*.55:.0f} {x-r*.4:.0f},{y-r*.62:.0f} {x},{y-r*.6:.0f} C{x+r*.4:.0f},{y-r*.62:.0f} {x+r*.9:.0f},{y-r*.55:.0f} {x+r},{y} Q{x},{y+r*.2:.0f} {x-r},{y}Z" fill="{c}"/>'
    return (ln("M716,330 C690,300 706,262 668,228 C652,214 640,206 634,190 M692,276 C672,268 650,270 632,276", WOOD_D, 12)
            + fan(630,192,52,LEAF) + fan(676,226,44,LEAF_D) + fan(622,276,38,LEAF_D) + fan(688,166,34,LEAF_D))
def scene(who, se=False):
    """Room: painted lower wall as in older flats, chair back against the side wall."""
    i = next(_id); X = -500
    win = (f'<circle cx="600" cy="214" r="122" fill="{COBALT}"/><circle cx="600" cy="214" r="109" fill="#FBFCFD"/><clipPath id="w{i}"><circle cx="600" cy="214" r="109"/></clipPath>'
           f'<g clip-path="url(#w{i})"><circle cx="546" cy="172" r="30" fill="{SUN}"/><path d="M470,300 Q540,236 604,292 T740,268 V340 H470Z" fill="#C9DDF0"/>{pine()}</g>')
    return (f'<svg width="100%" height="100%" viewBox="{"56 70 674 690" if se else "56 20 710 745"}" preserveAspectRatio="xMidYMax {"meet" if se else "slice"}"><rect x="{X}" y="-600" width="2000" height="1325" fill="{SKY}"/>'
            f'<rect x="{X}" y="470" width="2000" height="255" fill="#CDE0F1"/><rect x="{X}" y="462" width="2000" height="8" fill="#8FB1D6"/><rect x="{X}" y="725" width="2000" height="80" fill="{GROUND}"/>'
            f'<rect x="{X}" y="-600" width="{150-X}" height="1325" fill="#BFD6EC"/><rect x="143" y="-600" width="7" height="1325" fill="#A9C6E3"/>'
            f'{win}{table(494, 238, 425, 44)}<g transform="translate(512,345) scale(.235)">{mug("","","",False,shadow=False)}</g><g transform="translate(667,401) scale(.86)">{dumbbell((0,0))}</g>{sit(0, who, False)}</svg>')

def home(se=False, who="min", name=""):
    return f'''<div class="f c" style="background:{SKY}"><div class="px r sp" style="padding-top:{4 if se else 10}px;align-items:flex-start;position:relative;z-index:2"><div><div class="w" style="font-size:{34 if len(name)>2 else 38}px;line-height:1.2;white-space:nowrap">{name+"，" if name else ""}上午好</div><div class="soft" style="font-size:22px;margin-top:4px">1 月 22 日，星期五</div></div>
<div class="b" style="height:60px;width:{72 if name else 104}px;font-size:22px;background:#fff;color:{COBALT};border-radius:20px;gap:6px;flex:none;{"flex-direction:column;gap:0;font-size:20px;line-height:1.1" if name else ""}">{ic("gear",24)}设置</div></div><div class="f" style="margin-top:{8 if se else 16}px;border-top:4px solid #A9C6E3">{scene(who,se)}</div></div>
<div class="px" style="padding-top:{12 if se else 20}px;padding-bottom:{16 if se else 40}px;margin-bottom:-{16 if se else 40}px;background:{PAGE};position:relative;z-index:2;flex:none"><div class="r" style="font-size:26px;font-weight:600;justify-content:center;line-height:1.3">这周练了 1 次</div>
<div class="b b1" style="height:{92 if se else 108}px;margin-top:{10 if se else 16}px;border-radius:28px;flex-direction:column;gap:0"><div style="font-size:38px;line-height:1.2">开始练</div><div style="font-size:22px;line-height:1.3;font-weight:500">18 分钟，跟着做</div></div>
<div class="b b2" style="margin-top:{10 if se else 14}px;height:{60 if se else 68}px">{ic("cal",28)}练习日历</div></div>'''

def workout(se=False, who="min", p=1, sec="28", tip="身体挺直，慢慢推", nxt="单手划船"):
    name, f, x, w = POSES[p]; H = 178 if se else 252
    seg = "".join(f'<i style="flex:1;height:{14 if i==p else 8}px;border-radius:7px;background:{COBALT if i<=p else "#A9C1DC"}"></i>' for i in range(6))
    pose = lambda up, lab: (f'<div style="flex:1;text-align:center;overflow:hidden"><svg width="100%" height="{H-40}" viewBox="{x} 22 {w} 723" preserveAspectRatio="xMidYMax meet"><rect x="-900" y="725" width="3000" height="20" fill="{GROUND}"/>{f(up,who)}</svg>'
                            f'<div class="w" style="font-size:22px;line-height:40px">{lab}</div></div>')
    return f'''<div class="px f c" style="padding-top:{4 if se else 8}px;padding-left:20px;padding-right:20px"><div class="r sp" style="gap:18px"><div class="f"><div class="w" style="font-size:24px;line-height:1.25">第 1 轮，第 {p+1} 个</div><div class="r" style="gap:6px;height:14px;margin-top:9px">{seg}</div></div>
<div class="b" style="width:112px;height:60px;font-size:24px;background:#fff;color:{COBALT};border-radius:20px;flex:none">隐藏图</div></div>
<div class="card r" style="margin-top:{8 if se else 16}px;height:{H}px;overflow:hidden;align-items:flex-start">{pose(0,"开始")}<div style="width:2.5px;background:{SKY};height:100%"></div>{pose(1,"用力")}</div>
<div class="f c" style="justify-content:center;text-align:center"><div class="w" style="font-size:56px;line-height:1.12;white-space:nowrap">{name}</div>
<div class="din" style="font-size:{112 if se else 160}px;line-height:{.98 if se else 1};color:{COBALT};margin:{0 if se else 2}px 0 {0 if se else 4}px">{sec}</div>
<div class="w" style="font-size:28px;line-height:1.3">{tip}</div><div class="soft" style="font-size:24px;margin-top:{0 if se else 4}px;line-height:1.3">下一个：{nxt}</div></div>
<div class="r" style="gap:14px;margin-top:{4 if se else 10}px"><div class="b b1" style="flex:2;height:84px;font-size:32px">{ic("pause",30)}暂停</div><div class="b b2" style="flex:1.1;height:84px;font-size:28px;gap:7px">{ic("skip",26)}跳过</div></div></div>'''

def done(se=False, name=""):
    return f'''<div class="f c" style="position:relative;text-align:center"><div class="px" style="padding-top:{14 if se else 38}px"><div class="w" style="font-size:42px;line-height:1.2">{name+"，" if name else ""}今天练完了</div><div class="soft" style="font-size:26px;margin-top:10px">歇一歇，喝口水</div></div>
<div class="f" style="margin-top:{4 if se else 10}px"><svg width="100%" height="100%" viewBox="{"-75 -30 570 430" if se else "-20 -120 460 520"}" preserveAspectRatio="xMidYMax slice"><rect x="-600" y="338" width="1700" height="26" fill="{WOOD}"/><rect x="-600" y="364" width="1700" height="400" fill="{WOOD_D}"/><g transform="translate(10,0)">{mug("一月","6","次",steam=not se)}</g></svg></div></div>
<div class="px" style="background:{PAGE};padding-top:{18 if se else 26}px;padding-bottom:{16 if se else 40}px;margin-bottom:-{16 if se else 40}px"><div class="r" style="justify-content:center;gap:8px;font-size:24px;margin-bottom:{14 if se else 22}px">{ic("yes",26,LEAF)}已经记好了</div><div class="b b1" style="height:84px;font-size:32px">好的</div></div>'''

DAYS = "一二三四五六日"
def strip(k, days, unknown=(), today=4, s=32, fs=15):
    o = ""
    for i, d in enumerate(DAYS):
        if i in days: m = mark(k, s, d, fs*48/s)
        elif i in unknown: m = f'<div class="r" style="width:{s-2}px;height:{s-2}px;border:1.8px dashed {LINE};border-radius:50%;justify-content:center;font-size:15px;color:{SOFT}">{d}</div>'
        else: m = f'<div class="r" style="width:{s-2}px;height:{s-2}px;border-radius:50%;justify-content:center;font-size:{fs}px;color:{SOFT};{"background:#EEF2F6" if i<=today else ""}">{d}</div>'
        o += f'<div class="r" style="flex:1;justify-content:center">{m}</div>'
    return f'<div class="r" style="margin:0 -6px">{o}</div>'
def elder_row(k, ch, rel, last, right, days, unk=(), first=False):
    return f'''<div style="padding:17px 18px 18px;{"" if first else f"border-top:1.5px solid {HAIR}"}"><div class="r" style="gap:13px;margin-bottom:14px">{mark(k,46,ch)}<div class="f"><div class="w" style="font-size:21px;line-height:1.25">{rel}</div><div class="soft" style="font-size:16px;margin-top:1px">{last}</div></div><div class="r w" style="gap:4px;font-size:21px">{right}{ic("next",18,LINE)}</div></div>{strip(k,days,unk)}</div>'''
def dash(se=False):
    return f'''<div class="fam f c"><div class="r sp" style="height:46px"><div class="r w" style="gap:5px;font-size:18px">我们家{ic("down",18)}</div><div class="r" style="gap:20px">{ic("plus",25,COBALT)}{ic("gear",25,COBALT)}</div></div>
<div class="w" style="font-size:32px;line-height:1.28;margin-top:8px">这周，三位长辈<br>都练过了</div><div class="soft" style="font-size:16px;margin:8px 0 20px">1 月 22 日，周五，10:08 更新</div>
<div class="card">{elder_row("circle","王","妈妈","今天练过","2 次",[1,4],first=True)}{elder_row("square","张","爸爸","周三练过","1 次",[2])}{elder_row("begonia","李","外婆","周二以后还没收到消息","1 次",[0],[2,3,4])}</div>
<div class="f"></div><div class="r soft" style="gap:10px;font-size:15px;line-height:1.45;padding:0 4px 8px">{ic("lock",22,SOFT,2.2)}<div>这里只有练没练。累不累、哪里不舒服，只留在长辈自己的手机上。</div></div></div>'''
def detail(se=False):
    col, vals, wk = P6["circle"], [2,1,2,2,2,2,1,2], ["11/30","","12/14","","12/28","","1/11","本周"]; X = lambda i: 58+i*34
    bars = "".join(f'<path d="M{X(i)-11},98 V{98-v*36+5} q0,-5 5,-5 h12 q5,0 5,5 V98Z" fill="{col}" opacity="{1 if v>1 else .55}"/>' for i, v in enumerate(vals))
    xl = "".join(f'<text x="{X(i)}" y="118" text-anchor="middle">{t}</text>' for i, t in enumerate(wk))
    chart = f'<svg width="317" height="122" viewBox="0 0 317 122" font-size="13" fill="{SOFT}">{bars}<path d="M40,98.8 H317" stroke="{LINE}" stroke-width="1.5"/><path d="M40,26 H317" stroke="{SOFT}" stroke-width="1.5" stroke-dasharray="5 5"/><text x="0" y="31">2 次</text><text x="0" y="67">1 次</text>{xl}</svg>'
    tr = {1,5,8,12,19,22}; cells = "".join(f'<div style="height:35px;font-size:14px;line-height:30px" class="soft">{d}</div>' for d in DAYS) + "<div></div>"*4
    for d in range(1, 32):
        cells += f'<div class="r" style="height:37px;justify-content:center">' + (mark("circle", 34, d, 20) if d in tr else f'<span style="font-size:16px;color:{INK if d<=22 else LINE}">{d}</span>') + '</div>'
    return f'''<div class="fam f c"><div class="r w" style="height:46px;font-size:18px;gap:3px;color:{COBALT};margin-left:-7px">{ic("back",24)}我们家</div>
<div class="r" style="gap:14px;margin-top:4px">{mark("circle",60,"王")}<div class="f"><div class="w" style="font-size:28px;line-height:1.2">妈妈</div><div class="soft" style="font-size:16px;margin-top:3px">今天练过</div></div><div class="b" style="height:50px;width:122px;background:{COBALT};color:#fff;font-size:18px;border-radius:17px;gap:7px">{ic("phone",21)}打电话</div></div>
<div class="card" style="padding:18px 18px 14px;margin-top:22px"><div class="r sp" style="align-items:baseline"><div class="w" style="font-size:21px">这周练了 2 次</div><div class="soft" style="font-size:15px">虚线是每周目标</div></div><div style="margin-top:4px">{chart}</div></div>
<div class="card" style="padding:18px 14px 12px;margin-top:14px"><div class="r sp" style="padding:0 4px 8px"><div class="w" style="font-size:21px">一月，练了 6 次</div><div class="r" style="gap:18px">{ic("back",22,COBALT)}{ic("next",22,"#A9B4C3")}</div></div><div style="display:grid;grid-template-columns:repeat(7,1fr);text-align:center">{cells}</div></div>
<div class="f"></div></div>'''

def qr(px):
    m = [l.strip() for l in open(os.path.join(V3, "qr.txt")) if l.strip()]; n = len(m)
    d = "".join(f"M{x},{y}h1v1h-1z" for y, l in enumerate(m) for x, c in enumerate(l) if c == "1")
    return f'<svg width="{px}" height="{px}" viewBox="0 0 {n} {n}" shape-rendering="crispEdges"><path d="{d}" fill="{INK}"/></svg>'
def nav(step): return f'<div class="r sp" style="height:46px;color:{COBALT}"><div class="r w" style="gap:3px;font-size:18px;margin-left:-7px">{ic("back",24)}返回</div><div class="soft" style="font-size:16px">第 {step} 步，共 2 步</div></div>'
def invite(se=False):
    return f'''<div class="fam f c">{nav(2)}<div class="w" style="font-size:32px;line-height:1.28;margin-top:8px">接上妈妈的手机</div><div class="soft" style="font-size:18px;line-height:1.5;margin-top:6px">打开妈妈手机的相机，对准这个码。</div>
<div class="c" style="margin-top:24px;background:#fff;border:9px solid {COBALT};border-radius:38px;padding:24px 0 20px;align-items:center"><div>{qr(232)}</div>
<div class="soft" style="font-size:16px;margin-top:14px">扫不了，就在妈妈的 App 里输入</div><div class="din" style="font-size:44px;letter-spacing:3px;line-height:1.2;color:{COBALT}">482 916</div></div>
<div class="r" style="gap:14px;margin-top:22px;padding:0 4px"><svg width="30" height="30" viewBox="0 0 26 26" style="flex:none"><circle cx="13" cy="13" r="10.5" fill="none" stroke="#C3D4E8" stroke-width="4"/><path d="M13,2.5 A10.5,10.5 0 0 1 23.5,13" fill="none" stroke="{COBALT}" stroke-width="4" stroke-linecap="round"/></svg><div style="font-size:17px;line-height:1.45"><span class="w">正在等妈妈点“同意”</span><br><span class="soft">这个码 10 分钟内有效</span></div></div>
<div class="f"></div><div class="b" style="height:56px;border:2.5px solid {COBALT};color:{COBALT};background:#fff;border-radius:18px;font-size:19px">{ic("link",22)}不在身边，发链接过去</div></div>'''
def consent(se=False):
    li = lambda t, k: f'<div class="r" style="gap:12px;font-size:24px;line-height:1.35;margin-top:{8 if se else 14}px">{ic(k,28,LEAF if k=="yes" else COBALT)}{t}</div>'
    return f'''<div class="px f c" style="padding-top:{8 if se else 24}px"><div class="w" style="font-size:36px;line-height:1.28">张敏想看您<br>哪天练过</div>
<div class="soft" style="font-size:22px;margin-top:{12 if se else 28}px">张敏的手机上会这样显示：</div>
<div style="background:#fff;border:5px solid {COBALT};border-radius:26px;padding:{12 if se else 18}px 16px;margin-top:10px"><div class="r sp" style="margin-bottom:{10 if se else 16}px"><div class="r w" style="gap:11px;font-size:24px">{mark("circle",42,"王")}王秀兰</div><div class="w" style="font-size:24px">这周 1 次</div></div>{strip("circle",[1],(),4,40,20)}</div>
<div style="margin-top:{6 if se else 16}px">{li("哪里不舒服，不给张敏看","lock")}{li("您随时可以停","yes")}</div><div class="f"></div><div class="b b1" style="height:84px;font-size:32px">同意</div><div class="b b2" style="margin-top:14px">先不用</div></div>'''

def pick(se=False, sel="guo"):
    h = 91 if se else 122; t = ""
    for w in ORDER:
        on = w == sel; bg = "#fff" if on else "#E6EEF6"
        fig = person(w, (200, 640), 0, (205, 928), ((212, 670), 1, 176, False), ((234, 670), 1, 172, False), head_a=0)
        t += (f'<div style="position:relative;height:{h}px;border-radius:24px;overflow:hidden;background:{bg};{f"box-shadow:inset 0 0 0 6px {COBALT}" if on else ""}"><svg width="100%" height="{h}" viewBox="{"62 296 350 194" if se else "88 296 290 194"}" preserveAspectRatio="xMidYMid slice">{fig}</svg>'
              + (f'<div style="position:absolute;inset:0;border-radius:24px;box-shadow:inset 0 0 0 6px {COBALT}"></div><div class="r" style="position:absolute;right:12px;top:12px;width:38px;height:38px;border-radius:19px;background:{COBALT};justify-content:center">{ic("yes",24,"#fff")}</div>' if on else "") + '</div>')
    return f'''<div class="f c" style="padding:{4 if se else 10}px 20px 0"><div class="w" style="font-size:36px;line-height:1.25">选一位陪您练</div><div class="soft" style="font-size:22px;margin-top:4px">以后在“设置”里可以换</div>
<div style="display:grid;grid-template-columns:1fr 1fr;gap:{10 if se else 12}px;margin-top:{10 if se else 20}px">{t}</div><div class="f"></div><div class="b b1" style="height:{80 if se else 84}px;font-size:32px">就选这位</div></div>'''

def address(se=False):
    fld = lambda lab, v: f'<div style="margin-top:18px"><div class="soft" style="font-size:16px;margin-bottom:7px">{lab}</div><div class="r" style="height:54px;border:2px solid {LINE};border-radius:16px;background:#fff;padding:0 16px;font-size:20px">{v}</div></div>'
    def opt(t, d, on, last=False):
        dot = f'<div class="r" style="width:26px;height:26px;border-radius:13px;justify-content:center;flex:none;{f"background:{COBALT}" if on else f"border:2px solid {LINE}"}">{ic("yes",17,"#fff",3) if on else ""}</div>'
        return f'<div class="r" style="gap:13px;min-height:62px;padding:9px 16px;{"" if last else f"border-bottom:1.5px solid {HAIR}"}">{dot}<div class="f"><div class="{"w" if on else ""}" style="font-size:19px;line-height:1.3">{t}</div><div class="soft" style="font-size:15px;line-height:1.35">{d}</div></div></div>'
    return f'''<div class="fam f c">{nav(1)}<div class="w" style="font-size:32px;line-height:1.28;margin-top:8px">添加长辈</div>{fld("名字","王秀兰")}{fld("我叫TA","妈妈")}
<div class="r sp" style="margin-top:24px"><div class="w" style="font-size:19px">App 怎么叫妈妈</div><div class="r w" style="gap:6px;color:{COBALT};font-size:17px">{ic("sound",22)}听一听</div></div>
<div class="card" style="margin-top:9px;overflow:hidden">{opt("只说“您”","“上午好。这周练了 1 次。”",1)}{opt("王老师","“王老师，上午好。”",0)}{opt("秀兰","“秀兰，上午好。”",0)}{opt("自己写一个","比如街坊平时怎么叫",0,True)}</div>
<div class="soft" style="font-size:16px;margin-top:11px;line-height:1.45">不确定就不用改。妈妈在自己手机上随时能换。</div><div class="f"></div><div class="b" style="height:58px;background:{COBALT};color:#fff;border-radius:18px;font-size:20px">下一步</div></div>'''

SCREENS = {"01_elder_home": (home, "9:41", SKY), "02_workout_player": (workout, "9:46", SKY), "03_checkin_done": (done, "10:02", REST), "04_family_overview": (dash, "10:08", PAGE),
           "05_elder_detail": (detail, "10:08", PAGE), "06_invite_elder": (invite, "9:20", PAGE), "07_elder_consent": (consent, "9:21", PAGE), "09_character_pick": (pick, "9:22", PAGE), "10_address_setup": (address, "9:18", PAGE)}
def page(name, body, w, h, k, bg="#E9EFF5"):
    p = os.path.join(TMP, name+".html")
    open(p, "w").write(f'<!doctype html><meta charset=utf-8><style>{CSS}html,body{{width:{w}px;height:{h}px;overflow:hidden;background:{bg}}}</style><body>{body}')
    return (p, os.path.join(OUT, name+".png"), w, h, k)
if __name__ == "__main__":
    jobs = [page(n, f'<div style="display:grid;place-items:center;height:100%">{phone(f(), t, bg)}</div>', 495, 954, 3) for n, (f, t, bg) in SCREENS.items() if len(sys.argv) < 2 or any(a in n for a in sys.argv[1:])]
    for r in shot(jobs): print(r)
