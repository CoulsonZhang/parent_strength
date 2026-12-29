#!/usr/bin/env python3
"""Build V3 mockups. python3 tools/v3/build_mockups.py [name ...]"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from illus import *
from shot import shot
ROOT = os.path.dirname(os.path.dirname(HERE)); OUT = os.path.join(ROOT, "mockups"); TMP = os.path.join(HERE, "html")
os.makedirs(OUT, exist_ok=True); os.makedirs(TMP, exist_ok=True)

PAGE, INK, SOFT, REST, LINE, RED = "#F5F7F6", "#14213A", "#46536A", "#FFEFC7", "#6B788C", "#9B1C1C"
P6 = dict(square="#204AB0", circle="#AA1758", begonia="#0F5828", diamond="#9A6417", hex="#2B1A51", leaf="#22808F")
S = {"square": '<rect x="4" y="4" width="40" height="40" rx="6"/>', "circle": '<circle cx="24" cy="24" r="22"/>',
     "begonia": '<path d="M24,10 A12.4,12.4 0 0 1 38,24 A12.4,12.4 0 0 1 24,38 A12.4,12.4 0 0 1 10,24 A12.4,12.4 0 0 1 24,10Z"/><circle cx="15.5" cy="15.5" r="12.5"/><circle cx="32.5" cy="15.5" r="12.5"/><circle cx="15.5" cy="32.5" r="12.5"/><circle cx="32.5" cy="32.5" r="12.5"/>',
     "diamond": '<rect x="7.5" y="7.5" width="33" height="33" rx="5" transform="rotate(45 24 24)"/>',
     "hex": '<path d="M13,4 H35 L46,24 L35,44 H13 L2,24Z" stroke-width="3" stroke-linejoin="round"/>',
     "leaf": '<path d="M4,4 H26 A18,18 0 0 1 44,22 V44 H22 A18,18 0 0 1 4,26Z"/>'}
def mark(k, size=18, ch="", c=None):
    c = c or P6[k]
    t = f'<text x="24" y="32" text-anchor="middle" font-size="23" font-weight="600" fill="#fff" stroke="none">{ch}</text>' if ch else ""
    return f'<svg class="mk" width="{size}" height="{size}" viewBox="0 0 48 48"><g fill="{c}" stroke="{c}" stroke-width="0">{S[k]}</g>{t}</svg>'

CSS = f'''@font-face{{font-family:"SFR";src:url("file:///System/Library/Fonts/SFNS.ttf")}}
*{{box-sizing:border-box;margin:0;padding:0}}body{{font-family:"PingFang SC";color:{INK};-webkit-font-smoothing:antialiased}}
svg{{display:block}}.mk{{display:inline-block;flex:none}}
.phone{{position:relative;background:#0B1222;box-shadow:0 0 0 1.5px #4A5670,0 26px 50px -14px rgba(20,48,94,.38)}}
.scr{{position:relative;overflow:hidden;display:flex;flex-direction:column;background:{PAGE}}}
.sb{{flex:none;display:flex;justify-content:space-between;align-items:center;font:600 17px "SFR","PingFang SC"}}
.isl{{position:absolute;left:50%;top:11px;width:122px;height:36px;margin-left:-61px;border-radius:20px;background:#000;z-index:9}}
.bar{{position:absolute;left:50%;bottom:8px;width:136px;height:5px;margin-left:-68px;border-radius:3px;background:{INK};z-index:9}}
.b{{display:flex;align-items:center;justify-content:center;border-radius:20px;font-weight:600;gap:8px}}
.b1{{background:{NAVY};color:#fff;height:80px;font-size:30px}}.b2{{background:#fff;border:2.5px solid {NAVY};height:64px;font-size:26px}}
.din{{font-family:"DIN Alternate","PingFang SC";font-weight:700}}.f{{flex:1;min-height:0}}.r{{display:flex;align-items:center}}
.sp{{justify-content:space-between}}.px{{padding-left:20px;padding-right:20px}}.soft{{color:{SOFT}}}
.card{{background:#fff;border-radius:22px}}h1{{font-size:34px;line-height:1.28;font-weight:600}}'''
def status(t, se):
    if se: return f'<div class="sb" style="height:20px;padding:0 8px;font-size:12px"><span>{t}</span><span>100%</span></div>'
    ic = f'<svg width="76" height="15" viewBox="0 0 76 15" fill="{INK}"><rect x="0" y="9" width="3.4" height="5" rx="1"/><rect x="5" y="6.5" width="3.4" height="7.5" rx="1"/><rect x="10" y="3.8" width="3.4" height="10.2" rx="1"/><rect x="15" y="1" width="3.4" height="13" rx="1"/><path d="M25,5.4 a11,11 0 0 1 15,0 l-1.7,1.8 a8.4,8.4 0 0 0 -11.6,0Z M28,8.5 a6.7,6.7 0 0 1 9,0 l-1.8,1.8 a4,4 0 0 0 -5.4,0Z M32.5,14 l-1.8,-2 a2.6,2.6 0 0 1 3.6,0Z"/><rect x="47" y="1.5" width="23" height="12" rx="3.6" fill="none" stroke="{INK}" opacity=".45"/><rect x="49" y="3.5" width="19" height="8" rx="2"/><rect x="71.4" y="5.5" width="1.8" height="4" rx=".9" opacity=".5"/></svg>'
    return f'<div class="sb" style="height:59px;padding:8px 30px 0 46px"><span>{t}</span>{ic}</div>'
def phone(html, t="9:41", bg=PAGE, se=False):
    w, h = (375, 667) if se else (393, 852)
    r, pad = (0, 0) if se else (52, 11)
    chrome = "" if se else '<div class="isl"></div><div class="bar"></div>'
    return (f'<div class="phone" style="width:{w+2*pad}px;padding:{pad}px;border-radius:{r+pad}px"><div class="scr" style="width:{w}px;height:{h}px;border-radius:{r}px;background:{bg}">'
            f'{status(t, se)}{chrome}{html}<div style="flex:none;height:{16 if se else 40}px"></div></div></div>')

def scene(se=False):
    needles = "".join(f'<ellipse cx="{x}" cy="{y}" rx="{a}" ry="{b}" fill="{c}"/>' for x,y,a,b,c in
        [(690,196,58,17,LEAF),(640,216,44,14,"#1E5840"),(716,250,46,14,"#1E5840"),(664,268,34,11,LEAF)])
    m = f'<g transform="translate(540,340) scale(.24)">{mug("","","",False)}</g>'
    wins = (f'<circle cx="640" cy="200" r="128" fill="{NAVY}"/><circle cx="640" cy="200" r="117" fill="#F9FBFC"/>'
            f'<clipPath id="w"><circle cx="640" cy="200" r="117"/></clipPath><g clip-path="url(#w)"><circle cx="588" cy="166" r="35" fill="{SUN}"/>'
            f'<path d="M500,300 Q570,232 640,286 T780,262 V340 H500Z" fill="#C5D8EA"/><path d="M770,316 C738,286 742,240 706,206 M724,262 L664,266" stroke="{WOOD_D}" stroke-width="11" fill="none" stroke-linecap="round"/>{needles}</g>')
    cal = (f'<g transform="translate(66,150)"><rect x="0" y="0" width="106" height="128" rx="8" fill="#fff"/><path d="M0,34 V8 Q0,0 8,0 H98 Q106,0 106,8 V34Z" fill="{NAVY}"/>'
           f'<text x="53" y="102" text-anchor="middle" font-family="DIN Alternate" font-weight="700" font-size="66" fill="{NAVY}">22</text><circle cx="30" cy="0" r="6" fill="#8C99AB"/><circle cx="76" cy="0" r="6" fill="#8C99AB"/></g>')
    return (f'<svg width="100%" height="100%" viewBox="{"0 60 786 705" if se else "0 0 786 790"}" preserveAspectRatio="xMidYMax {"meet" if se else "slice"}"><rect x="-600" y="-600" width="2000" height="1325" fill="{SKY}"/><rect x="-600" y="725" width="2000" height="80" fill="#B9CEE3"/>'
            f'{wins}{cal}{table(530, 226, 425)}{m}<g transform="translate(694,400) scale(.9)">{dumbbell((0,0))}</g>{sit(0)}</svg>')

def home(se=False):
    return f'''<div style="flex:1;min-height:0;display:flex;flex-direction:column">
<div class="px r sp" style="padding-top:{2 if se else 8}px;align-items:flex-start"><div><h1>秀兰，上午好</h1><div class="soft" style="font-size:20px;font-weight:500;margin-top:2px">1 月 22 日　星期五</div></div>
<div class="soft" style="font-size:20px;font-weight:500;padding-top:12px">家人查看</div></div><div class="f" style="margin-top:6px">{scene(se)}</div></div>
<div class="px" style="background:{PAGE};padding-top:{14 if se else 22}px;margin-bottom:-{16 if se else 40}px;padding-bottom:{16 if se else 40}px;flex:none"><div style="font-size:36px;font-weight:600;line-height:1.2">今天练 18 分钟</div>
<div class="soft" style="font-size:24px;margin:4px 0 {12 if se else 20}px">这周练了 1 次</div>
<div class="b b1" style="height:{80 if se else 92}px;font-size:34px">开始练</div><div class="b b2" style="margin-top:16px;height:{60 if se else 64}px">看练习日历</div></div>'''

def workout(se=False):
    seg = "".join(f'<i style="flex:1;height:10px;border-radius:5px;background:{NAVY if i<2 else "#A9BFD8"};{"" if i!=1 else "box-shadow:0 0 0 3px #fff"}"></i>' for i in range(6))
    H = 150 if se else 206
    pose = lambda up, lab: (f'<div style="width:50%;text-align:center"><svg width="100%" height="{H-28}" viewBox="{"170 30 570 715"}">{rect(170,725,570,20,"#B9CEE3",0)}{push(up)}</svg>'
                            f'<div style="font-size:20px;font-weight:500;line-height:28px" class="soft">{lab}</div></div>')
    return f'''<div class="px" style="flex:1;display:flex;flex-direction:column;padding-top:{4 if se else 6}px">
<div class="r sp"><div><div style="font-size:26px;font-weight:600;line-height:1.25">第 1 轮</div><div style="font-size:24px;line-height:1.3">第 2 个，共 6 个</div></div>
<div class="b b2" style="width:104px;height:60px;font-size:24px;border-radius:18px">隐藏图</div></div>
<div class="r" style="gap:7px;margin:{8 if se else 14}px 2px {10 if se else 16}px">{seg}</div>
<div class="card r" style="padding:10px 8px 6px">{pose(0,"开始")}<svg width="16" height="30" viewBox="0 0 16 30" style="flex:none;margin:0 -8px"><path d="M3,3 L13,15 L3,27" fill="none" stroke="{NAVY}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/></svg>{pose(1,"用力")}</div>
<div class="f" style="display:flex;flex-direction:column;justify-content:center;text-align:center">
<div style="font-size:56px;font-weight:600;line-height:1.15;white-space:nowrap">推墙俯卧撑</div>
<div class="din" style="font-size:{120 if se else 164}px;line-height:{.95 if se else 1.02};color:{NAVY}">28</div>
<div style="font-size:28px;font-weight:600;line-height:1.3">身体挺直，慢慢推</div><div class="soft" style="font-size:24px;margin-top:{0 if se else 6}px;line-height:1.3">下一个：单手划船</div></div>
<div class="r" style="gap:16px;margin-top:8px"><div class="b b1" style="flex:2">暂停</div><div class="b b2" style="flex:1;height:80px;font-size:28px">跳过</div></div></div>'''

def done(se=False):
    return f'''<div class="px" style="flex:1;display:flex;flex-direction:column;text-align:center;padding-top:{16 if se else 40}px">
<h1 style="font-size:38px">秀兰，今天练完了</h1><div class="soft" style="font-size:24px;margin-top:8px">已经记好了</div>
<div class="f r" style="justify-content:center;padding:12px 0"><svg height="100%" style="max-height:352px" viewBox="0 20 420 345"><g transform="translate(10,0)">{mug("一月","6","次")}</g></svg></div>
<div style="font-size:28px;font-weight:600;margin-bottom:{16 if se else 34}px">歇一歇，喝口水</div><div class="b b1">好的</div></div>'''

CHEV = f'<svg width="9" height="16" viewBox="0 0 9 16" style="flex:none"><path d="M1.5,1.5 L7.5,8 L1.5,14.5" fill="none" stroke="{LINE}" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/></svg>'
BACK = f'<svg width="11" height="19" viewBox="0 0 11 19"><path d="M9,2 L2,9.5 L9,17" fill="none" stroke="{NAVY}" stroke-width="2.8" stroke-linecap="round" stroke-linejoin="round"/></svg>'
TEL = '<svg width="17" height="17" viewBox="0 0 24 24" fill="#fff"><path d="M6.6,10.8c1.5,2.9 3.7,5.1 6.6,6.6l2.2,-2.2c.3,-.3 .7,-.4 1,-.2 1.1,.4 2.3,.6 3.6,.6 .6,0 1,.4 1,1V20c0,.6 -.4,1 -1,1C10.6,21 3,13.4 3,4c0,-.6 .4,-1 1,-1h3.5c.6,0 1,.4 1,1 0,1.3 .2,2.5 .6,3.6 .1,.3 0,.7 -.2,1z"/></svg>'
def strip(k, days, unknown=()):
    s = ""
    for i, d in enumerate("一二三四五六日"):
        if i in days: m = mark(k, 20)
        elif i in unknown: m = f'<b style="font:600 14px/20px \'PingFang SC\';color:{SOFT}">?</b>'
        else: m = f'<i style="width:6px;height:6px;border-radius:3px;background:{"#A3AEBD" if i<=4 else "#D5DBE3"}"></i>'
        s += f'<div style="flex:1;text-align:center"><div style="font-size:12px;color:{INK if i==4 else SOFT};font-weight:{600 if i==4 else 400};line-height:15px">{d}</div><div class="r" style="height:22px;justify-content:center">{m}</div></div>'
    return f'<div class="r" style="margin-top:7px">{s}</div>'
def elder_row(k, ch, rel, name, right, last, days, unk=(), first=False):
    return f'''<div style="padding:12px 14px 9px;{"" if first else "border-top:1px solid #E3E8EE"}"><div class="r" style="gap:12px">{mark(k,46,ch)}<div class="f"><div class="r sp"><div style="font-size:19px;font-weight:600">{rel}<span class="soft" style="font-size:14px;font-weight:400;margin-left:7px">{name}</span></div>
<div class="r" style="gap:8px;font-size:17px;font-weight:600">{right}{CHEV}</div></div><div class="soft" style="font-size:15px;margin-top:1px">{last}</div></div></div>{strip(k,days,unk)}</div>'''
def dash(se=False):
    return f'''<div class="px" style="flex:1;padding-left:16px;padding-right:16px"><div class="r sp" style="height:42px;font-size:17px;font-weight:600"><div class="r" style="gap:7px">我们家<svg width="12" height="8" viewBox="0 0 12 8"><path d="M1.5,1.5 L6,6 L10.5,1.5" fill="none" stroke="{INK}" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/></svg></div><div>设置</div></div>
<div style="font-size:29px;font-weight:600;line-height:1.3;margin-top:4px">这周，三位长辈<br>都练过了</div><div class="soft" style="font-size:15px;margin:5px 0 14px">1 月 22 日 周五　10:08 刷新</div>
<div style="background:{REST};border-radius:22px;padding:14px 16px 16px"><div style="font-size:19px;font-weight:600">妈妈的膝盖，值得问一句</div><div style="font-size:16px;margin:4px 0 12px;line-height:1.45">最近 4 次里，有 2 次说膝盖不舒服。</div>
<div class="r" style="gap:10px"><div class="b" style="flex:1;height:46px;background:{NAVY};color:#fff;font-size:17px;border-radius:14px">{TEL}打电话</div><div class="b" style="flex:1;height:46px;background:#fff;font-size:17px;border-radius:14px">看记录</div></div></div>
<div class="card" style="margin-top:14px">{elder_row("circle","王","妈妈","王秀兰","2 次","今天，适中，没有不舒服",[1,4],first=True)}{elder_row("square","张","爸爸","张建国","1 次","周三，适中，没有不舒服",[2])}{elder_row("begonia","李","外婆","李玉珍","截至周二 1 次","3 天前更新",[0],[2,3,4])}</div>
<div class="r" style="justify-content:center;height:52px;font-size:17px;font-weight:600;color:{NAVY}">＋ 添加长辈</div></div>'''

def detail(se=False):
    col, vals, wk = P6["circle"], [2,1,2,2,2,2,1,2], ["11/30","","12/14","","12/28","","1/11","本周"]
    X = lambda i: 70+i*34
    bars = "".join(f'<path d="M{X(i)-9},92 V{92-v*32+4} q0,-4 4,-4 h10 q4,0 4,4 V92Z" fill="{col}"/>' for i, v in enumerate(vals))
    xl = "".join(f'<text x="{X(i)}" y="108" text-anchor="middle">{t}</text>' for i, t in enumerate(wk))
    c1 = f'<svg width="329" height="112" viewBox="0 0 329 112" font-size="12" fill="{SOFT}"><path d="M44,92 H329" stroke="#D5DBE3"/>{bars}<path d="M44,28 H329" stroke="{SOFT}" stroke-width="1.5" stroke-dasharray="6 4"/><text x="0" y="32">2 次</text><text x="0" y="64">1 次</text><text x="329" y="20" text-anchor="end">目标：每周 2 次</text>{xl}</svg>'
    eff, knee = [1,2,1,1,1,2,2,1], [5,6]; d = ["12/25","","1/1","","1/8","1/12","1/19","今天"]
    rows = ["轻松","适中","偏难","太难"]
    g = "".join(f'<text x="0" y="{84-r*24+5}">{t}</text><path d="M44,{84-r*24} H329" stroke="#E3E8EE"/>' for r, t in enumerate(rows))
    dots = "".join(f'<circle cx="{X(i)}" cy="{84-e*24}" r="7" fill="{NAVY}" stroke="#fff" stroke-width="2"/>' for i, e in enumerate(eff))
    hl = "".join(f'<rect x="{X(i)-15}" y="0" width="30" height="128" rx="9" fill="{REST}"/>' for i in knee)
    ks = "".join(f'<rect x="{X(i)-6}" y="110" width="12" height="12" rx="2.5" transform="rotate(45 {X(i)} 116)" fill="{WOOD_D}"/>' if i in knee else f'<circle cx="{X(i)}" cy="116" r="2.5" fill="#A3AEBD"/>' for i in range(8))
    dl = "".join(f'<text x="{X(i)}" y="144" text-anchor="middle">{t}</text>' for i, t in enumerate(d))
    c2 = f'<svg width="329" height="148" viewBox="0 0 329 148" font-size="12" fill="{SOFT}">{hl}{g}{dots}<text x="0" y="120">膝盖</text>{ks}{dl}</svg>'
    return f'''<div class="px" style="flex:1;padding-left:16px;padding-right:16px"><div class="r" style="height:42px;font-size:17px;font-weight:600;gap:8px;color:{NAVY}">{BACK}我们家</div>
<div class="r" style="gap:14px;margin-top:2px">{mark("circle",60,"王")}<div class="f"><div style="font-size:26px;font-weight:600;line-height:1.2">妈妈</div><div class="soft" style="font-size:15px;margin-top:3px">王秀兰，已同步 10:08</div></div><div class="b" style="height:46px;width:106px;background:{NAVY};color:#fff;font-size:17px;border-radius:14px">{TEL}打电话</div></div>
<div class="card" style="padding:14px 16px 10px;margin-top:16px"><div class="r sp" style="align-items:baseline"><div style="font-size:19px;font-weight:600">这周练了 2 次</div><div class="soft" style="font-size:14px">近 8 周，6 周练满 2 次</div></div><div style="margin-top:10px">{c1}</div></div>
<div class="card" style="padding:14px 16px 12px;margin-top:12px"><div class="r sp" style="align-items:baseline"><div style="font-size:19px;font-weight:600">累不累，哪里不舒服</div><div class="soft" style="font-size:14px">最近 8 次</div></div><div style="margin-top:12px">{c2}</div>
<div style="font-size:16px;line-height:1.45;margin-top:8px;padding-top:10px;border-top:1px solid #E3E8EE">膝盖不舒服的两次，都跳过了椅子起立。</div></div>
<div class="card r sp" style="padding:0 16px;height:62px;margin-top:12px;font-size:17px"><div><b style="font-weight:600">今天 9:41</b><span class="soft" style="margin-left:10px;font-size:15px">19 分钟，适中，全部做完</span></div>{CHEV}</div>
<div class="r" style="justify-content:center;height:46px;font-size:17px;font-weight:600;color:{NAVY}">所有记录</div></div>'''

def qr(px):
    m = [l.strip() for l in open(os.path.join(HERE, "qr.txt")) if l.strip()]; n = len(m)
    d = "".join(f"M{x},{y}h1v1h-1z" for y, l in enumerate(m) for x, c in enumerate(l) if c == "1")
    return f'<svg width="{px}" height="{px}" viewBox="0 0 {n} {n}" shape-rendering="crispEdges"><path d="{d}" fill="{NAVY}"/></svg>'
def invite(se=False):
    return f'''<div class="px" style="flex:1;display:flex;flex-direction:column"><div class="r sp" style="height:42px;font-size:17px;font-weight:600;color:{NAVY}"><div class="r" style="gap:8px">{BACK}返回</div><div class="soft" style="font-weight:400;font-size:15px">第 2 步，共 2 步</div></div>
<div style="font-size:29px;font-weight:600;line-height:1.3;margin-top:6px">接上妈妈的手机</div><div class="soft" style="font-size:17px;line-height:1.5;margin-top:5px">打开妈妈手机的相机，对准这个码。</div>
<div class="card" style="margin-top:18px;border:7px solid {NAVY};border-radius:34px;padding:18px 0 16px;display:flex;flex-direction:column;align-items:center">
<div class="r" style="gap:10px;font-size:19px;font-weight:600">{mark("circle",36,"王")}妈妈<span class="soft" style="font-size:15px;font-weight:400">王秀兰</span></div><div style="margin:8px 0 4px">{qr(216)}</div>
<div class="soft" style="font-size:15px">扫不了？在 App 里输入</div><div class="din" style="font-size:38px;letter-spacing:3px;line-height:1.2;color:{NAVY}">482 916</div></div>
<div class="r" style="gap:12px;margin-top:16px;background:{SKY};border-radius:18px;padding:13px 16px"><svg width="26" height="26" viewBox="0 0 26 26" style="flex:none"><circle cx="13" cy="13" r="10.5" fill="none" stroke="#A9BFD8" stroke-width="4"/><path d="M13,2.5 A10.5,10.5 0 0 1 23.5,13" fill="none" stroke="{NAVY}" stroke-width="4" stroke-linecap="round"/></svg><div style="font-size:16px;line-height:1.4"><b style="font-weight:600">等妈妈的手机接上</b><br><span class="soft" style="font-size:15px">妈妈只要点一次“同意”。10 分钟内有效。</span></div></div>
<div class="f"></div><div class="b" style="height:54px;border:2px solid {NAVY};background:#fff;border-radius:16px;font-size:18px">不在身边，发链接过去</div></div>'''

def consent(se=False):
    li = lambda t, y: f'<div class="r" style="gap:12px;font-size:24px;line-height:1.35;margin-top:{8 if se else 12}px"><svg width="26" height="26" viewBox="0 0 26 26" style="flex:none"><path d="{"M4,14 L10,20 L22,6" if y else "M6,6 L20,20 M20,6 L6,20"}" fill="none" stroke="{LEAF if y else SOFT}" stroke-width="4.5" stroke-linecap="round" stroke-linejoin="round"/></svg>{t}</div>'
    return f'''<div class="px" style="flex:1;display:flex;flex-direction:column;padding-top:{12 if se else 26}px">{"" if se else f'<div style="height:150px;margin-bottom:22px"><svg height="150" viewBox="0 20 640 345">{mug("","","",True)}<g transform="translate(392,150) scale(.56)">{mug("","","",False)}</g></svg></div>'}
<h1>秀兰，张敏想看<br>您的练习记录</h1><div style="margin-top:{4 if se else 10}px">{li("练了哪几天",1)}{li("累不累，哪里不舒服",1)}{li("看不到位置和照片",0)}</div>
<div class="soft" style="font-size:22px;margin-top:{12 if se else 20}px">以后随时可以停。</div><div class="f"></div>
<div class="b b1">同意</div><div class="b b2" style="margin-top:16px">先不用</div></div>'''

SCREENS = {"01_elder_home": (home, "9:41", SKY), "02_workout_player": (workout, "9:46", SKY), "03_checkin_done": (done, "10:02", REST),
           "04_family_overview": (dash, "10:08", PAGE), "05_elder_detail": (detail, "10:08", PAGE), "06_invite_elder": (invite, "9:20", PAGE), "07_elder_consent": (consent, "9:21", PAGE)}
def page(name, body, w, h, k, bg="#E3EAF2"):
    p = os.path.join(TMP, name+".html")
    open(p, "w").write(f'<!doctype html><meta charset=utf-8><style>{CSS}html,body{{width:{w}px;height:{h}px;overflow:hidden;background:{bg}}}</style><body>{body}')
    return (p, os.path.join(OUT, name+".png"), w, h, k)
if __name__ == "__main__":
    jobs = []
    for n, (f, t, bg) in SCREENS.items():
        if len(sys.argv) > 1 and not any(a in n for a in sys.argv[1:]): continue
        jobs.append(page(n, f'<div style="display:grid;place-items:center;height:100%">{phone(f(), t, bg)}</div>', 495, 954, 3))
    for r in shot(jobs): print(r)
