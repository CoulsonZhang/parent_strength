#!/usr/bin/env python3
"""Round 7 style board, character sheet and motion preview. python3 tools/v7/boards2.py"""
import json
from screens2 import *
import art2; from art2 import _id
OP = 'opacity=".6"'
NAME = {"min":("齐耳短发","柿红毛衣，深靛长裤"), "guo":("白短发，眼镜","藏青衬衫外套，卡其裤"), "yue":("低马尾","藤黄半拉链运动衫"), "bo":("光头，短须","绛紫立领对襟衫")}
def svg(w, h, vb, body, st="", d=1.0): return f'<svg width="{w}" height="{h}" viewBox="{vb}" style="{st}">{defs(d)}{body}</svg>'
def bust(who, w, h, bg, mode="base", light=True, z=1.0):
    vw, vh = 230/z, 230/z*h/w; x0, y0 = 200+18-vw/2, 62
    i = next(_id); beam = f'<clipPath id="bb{i}"><path d="M{x0+vw*.62},{y0-10} H{x0+vw*1.1} L{x0+vw*.78},{y0+vh+10} H{x0+vw*.22}Z"/></clipPath>'
    s = rect(x0-20, y0-20, vw+40, vh+40, bg)
    if light: s += f'<g clip-path="url(#bb{i})">{rect(x0-20,y0-20,vw+40,vh+40,"#F6E5B4")}</g>'
    s += stand(who, 0) + (f'{beam}<g clip-path="url(#bb{i})">{stand(who,0,"lit")}</g>' if light else "")
    return svg(w, h, f"{x0} {y0} {vw} {vh}", s, "", .9)
def icon(kind, s):
    if kind == "A":
        b = rect(0,0,440,440,"#F3E0A2") + '<circle cx="285" cy="165" r="112" fill="#FFFBEA"/>' + ridge(440, 420, [(176,300)], RIDGES[5], 6, 460, 16, 3)
    elif kind == "B":
        t = lambda c: f'<text x="220" y="345" text-anchor="middle" font-family="Songti SC" font-weight="900" font-size="350" fill="{c}">朗</text>'
        b = rect(0,0,440,440,PINE) + t("#F6E5B4") + f'<clipPath id="ib{s}"><path d="M300,0 H440 V440 H110Z"/></clipPath><g clip-path="url(#ib{s})">{rect(0,0,440,440,"#F3E0A2")}{t(PINE)}</g>'
    else:
        b = rect(0,0,440,440,"#A9C0B7") + fill("M250,0 H440 V330 H90Z","#F6E5B4") + rect(0,330,440,110,"#8A5A3B") + rect(0,330,440,12,"#C98F56") + f'<g>{cup(105,338,"base",4.6)}</g>'
    return f'<svg width="{s}" height="{s}" viewBox="0 0 440 440" style="border-radius:{s*.225:.0f}px;flex:none">{defs(1)}{b}</svg>'
H2 = lambda t, sub="": f'<div style="display:flex;align-items:baseline;gap:18px;margin-bottom:22px"><div class="song" style="font-size:38px">{t}</div><div style="font-size:19px;color:{SOFT}">{sub}</div></div>'
def swatch(c, n, use, w, h, dark): return f'<div style="width:{w}px;height:{h}px;background:{c};color:{"#fff" if dark else INK};padding:14px 16px;display:flex;flex-direction:column;justify-content:space-between"><div style="font-size:22px;font-weight:600">{n}</div><div style="font-size:15px;line-height:21px">{use}<br><span style="font-family:SFR">{c}</span></div></div>'
def steps():
    o = ""
    for i, (t, d, f1) in enumerate([("1 大形","先只看轮廓，姿势要认得出",(0,0,0)),("2 光面","一束光，每个形体只分明暗两面",(1,0,0)),("3 颗粒","明暗交界打散成细点，不用渐变",(1,1,0)),("4 刀痕","衣褶、发丝、木纹用两头尖的刀口",(1,1,1))]):
        art2.STEP.update(plane=bool(f1[0]), grain=bool(f1[1]), cuts=bool(f1[2]))
        o += f'<div>{svg(394,330,"118 96 160 134",rect(80,50,300,220,CELADON)+stand("min",1),"",.9)}<div style="font-size:23px;font-weight:600;margin-top:12px">{t}</div><div style="font-size:17px;color:{SOFT};margin-top:3px">{d}</div></div>'
    art2.STEP.update(plane=True, grain=True, cuts=True); return f'<div style="display:flex;gap:32px">{o}</div>'
def directions():
    A = svg(536,300,"0 0 536 300", f'<g transform="scale(.6) translate(140 -62)">{room("min","base",5,False)}<clipPath id="dA"><path d="{beam()}"/></clipPath><g clip-path="url(#dA)">{room("min","lit",5,True)}</g></g>')
    duo = '<filter id="duo" color-interpolation-filters="sRGB"><feColorMatrix type="matrix" values=".3 .59 .11 0 0 .3 .59 .11 0 0 .3 .59 .11 0 0 0 0 0 1 0"/><feComponentTransfer><feFuncR type="discrete" tableValues=".07 .07 .07 .95 .95 .95"/><feFuncG type="discrete" tableValues=".10 .10 .10 .94 .94 .94"/><feFuncB type="discrete" tableValues=".11 .11 .11 .89 .89 .89"/></feComponentTransfer></filter>'
    B = svg(536,300,"0 0 536 300", f'<defs>{duo}</defs>{rect(0,0,536,300,"#F2F0E3")}{rect(0,0,236,300,"#121A1C")}<g filter="url(#duo)"><g transform="translate(236 0)">{mountains(300,300,6)}</g><g transform="translate(-190 -112) scale(1.5)">{stand("bo",0)}</g></g>{rect(236,0,3,300,"#F2F0E3")}<circle cx="443" cy="75" r="30" fill="{SHI}"/>')
    C = svg(536,300,"0 0 536 300", rect(0,0,536,300,"#8FA9A1")+fill("M330,0 H536 V230 H190Z","#F6E5B4")+rect(0,228,536,72,"#8A5A3B")+rect(0,228,536,7,"#C98F56")+f'<g transform="translate(150 232) scale(1.05)">{narcissus(0,0)}</g><g>{cup(262,232,"base",1.7)}</g><g transform="translate(436 206) scale(1.05)">{dumbbell((0,0))}</g>')
    t = [("A 山与光（推荐）","人、家、光。练一次，添一重山。",A),("B 刀与墨","黑白木刻加一点红。最有力，但暗部多，姿势不好认。",B),("C 案头","只画物件不画人。最安静，但教不了动作。",C)]
    return '<div style="display:flex;gap:32px">'+"".join(f'<div style="width:536px"><div style="outline:{"5px solid "+PINE if i==0 else "0"};outline-offset:5px">{s}</div><div style="font-size:25px;font-weight:600;margin-top:18px">{a}</div><div style="font-size:18px;color:{SOFT};margin-top:4px">{b}</div></div>' for i,(a,b,s) in enumerate(t))+'</div>'
def style_board():
    pal = [[(PINE,"松墨","主按钮、倒计时",300,190,1),(MIST,"月白","页面底色",250,190,0),("#BFD0C8","青灰","墙面，背光处",250,190,0),("#F6E5B4","晨光","只画光，不做按钮",250,190,0),(SHI,"柿红","今天这重山、印章、箭头",250,190,1),(INK,"墨","正文",186,190,1),(CARD,"纸","卡片、次按钮",186,190,0)]]
    small = [("#28435A","深靛"),("#35566E","藏青"),("#D29A3A","藤黄"),(WINE,"绛紫"),("#8A5A3B","胡桃木"),("#C98F56","木面受光"),("#7FA097","青瓷"),("#DDA27C","肤色"),("#A9674C","肤色背光"),("#B08F4C","秋山"),("#789990","远山"),("#435955","淡墨")]
    ps = '<div style="display:flex">'+"".join(swatch(*x) for x in pal[0])+'</div><div style="display:flex;margin-top:0">'+"".join(f'<div style="flex:1;height:74px;background:{c};color:{"#fff" if i not in (2,5,7) else INK};font-size:17px;padding:10px 12px">{n}</div>' for i,(c,n) in enumerate(small))+'</div>'
    ty = f'''<div style="display:flex;gap:56px;align-items:flex-start"><div style="width:500px"><div class="song" style="font-size:88px;line-height:1.15">今天练完了</div><div style="font-size:18px;color:{SOFT};margin-top:12px;line-height:27px">宋体特粗，36 以上。只用于问候、练完、月份。<br>看的用宋体。</div></div>
<div style="width:560px"><div style="font-size:74px;font-weight:600;line-height:1.25">推墙俯卧撑</div><div style="font-size:30px;font-weight:600;margin-top:4px">身体挺直，慢慢推</div><div style="font-size:18px;color:{SOFT};margin-top:12px;line-height:27px">苹方中粗。动作名、口令、按钮、安全提示。<br>要读懂的，一律用黑体。</div></div>
<div><div class="ny" style="font-size:140px;line-height:128px;color:{PINE}">0369</div><div style="font-size:18px;color:{SOFT};margin-top:14px;line-height:27px">New York 粗体，等宽数字。倒计时 118 至 164。</div></div></div>'''
    prog = '<div style="display:flex;gap:24px;align-items:flex-end">'+"".join(f'<div><div style="background:#FCFBF4;padding:10px 10px 0;box-shadow:0 10px 18px -12px rgba(18,48,46,.5),0 0 0 1px #D0DAD3">{svg(214,240,"0 0 230 258",mountains(230,258,n)+fleck(0,0,230,258,.5))}<div style="height:46px;display:flex;align-items:center;font-size:19px;font-weight:600">练过 {n} 次</div></div></div>' for n in (1,2,4,9))+'</div>'
    ics = '<div style="display:flex;gap:14px">'+"".join(f'<div style="width:176px"><div>{icon(k,164)}</div><div style="display:flex;gap:14px;align-items:flex-end;margin-top:16px">{icon(k,60)}{icon(k,29)}</div><div style="font-size:19px;font-weight:600;margin-top:14px">{a}</div><div style="font-size:16px;color:{SOFT};margin-top:3px;line-height:23px">{b}</div></div>' for k,a,b in [("A","山与光（推荐）","硬是山，朗是光"),("B","朗字受光","最好认字，最像书店"),("C","搪瓷缸重画","像喝水提醒")])+'</div>'
    busts = '<div style="display:flex;gap:16px">'+"".join(f'<div>{bust(w,406,400,"#BFD0C8")}<div style="font-size:23px;font-weight:600;margin-top:12px">{NAME[w][0]}</div></div>' for w in CAST)+'</div>'
    body = f'''<div style="padding:70px 64px"><div style="display:flex;align-items:flex-end;justify-content:space-between;margin-bottom:56px"><div><div class="song" style="font-size:112px;line-height:1.1">山与光</div><div style="font-size:28px;margin-top:14px">硬是山，朗是光。每练一次，添一重山。</div></div>{seal(112)}</div>
<div style="margin-bottom:62px">{H2("颜色","冷的底，暖的光，一点柿红")}{ps}</div><div style="margin-bottom:62px">{H2("字体")}{ty}</div><div style="margin-bottom:62px">{H2("画法","四步，每一步都能单独检查")}{steps()}</div>
<div style="margin-bottom:62px">{H2("人物","七头身，有年纪，也有精神")}{busts}</div><div style="display:flex;gap:44px;margin-bottom:62px"><div>{H2("这个月的山","几次都是完整的画")}{prog}</div><div>{H2("图标")}{ics}</div></div><div>{H2("三个方向")}{directions()}</div></div>'''
    return page("style_board", body, 1800, 3080, 1.6, MIST)
def character_sheet():
    crown, u = 120, (FLOOR-120)/7; W = 1800
    g = rect(0,0,1672,40,"none") + "".join(f'<path d="M0,{crown+i*u:.1f} H1672" stroke="#8FA9A1" stroke-width="1.6" stroke-dasharray="{"none" if i in (0,7) else "3 9"}"/><text x="0" y="{crown+i*u-7:.0f}" font-size="19" fill="{SOFT}" font-family="PingFang SC">{["头顶（不算头发）","1","2","3","4","5","6","地面"][i]}</text>' for i in range(8))
    g += "".join(f'<g transform="translate({60+i*400} 0)">{fill(f"M150,{FLOOR} h170 l-46,20 h-170Z","#8FA9A1",OP)}{stand(w,[1,0,2,3][i])}</g>' for i,w in enumerate(CAST))
    tops = '<div style="display:flex;gap:0;padding-left:60px">'+"".join(f'<div style="width:400px;padding-left:72px"><div style="font-size:28px;font-weight:600">{NAME[w][0]}</div><div style="font-size:19px;color:{SOFT};margin-top:4px">{NAME[w][1]}</div></div>' for w in CAST)+'</div>'
    heads = '<div style="display:flex;gap:16px">'+"".join(bust(w,406,360,"#BFD0C8",z=1.25) for w in CAST)+'</div>'
    wl = lambda x: rect(x,60,60,FLOOR-60,"#A9C0B7")+rect(x,60,8,FLOOR-60,"#F6E5B4")
    P4 = [("推墙俯卧撑",push(22,"guo")+wl(664),220),("单手划船",table(515,424,230)+row(1,"yue"),190),("屁股向后推",hinge(1,"bo"),110),("椅子起立，坐姿",rect(96,60,44,FLOOR-60,"#A9C0B7")+chair(142)+sit("min"),90)]
    poses = '<div style="display:flex;gap:16px">'+"".join(f'<div>{svg(406,470,f"{x} 95 575 666",rect(x,0,600,FLOOR,"#DCE5DD")+rect(x,FLOOR,600,80,"#8FA9A1")+b)}<div style="font-size:23px;font-weight:600;margin-top:12px">{n}</div></div>' for n,b,x in P4)+'</div>'
    body = f'''<div style="padding:70px 64px"><div class="song" style="font-size:76px">人物第二版</div><div style="font-size:24px;color:{SOFT};margin:10px 0 30px">七头身，站得直，衣服合身。没有红脸蛋，没有豆豆眼。</div>{svg(1672,760,"0 0 1672 760",g)}{tops}
<div style="margin-top:62px">{H2("近看","光从右边来，脸上只分两面")}{heads}</div><div style="margin-top:62px">{H2("用在动作里","换谁来练，关节位置都一样")}{poses}</div></div>'''
    return page("v2_characters", body, W, 2300, 1.6, MIST)
def motion():
    """Self-contained preview: the push-up loop at training tempo, and the new ridge being pressed in."""
    fr = [12+10*(1-math.cos(math.pi*i/14))/2 for i in range(15)]
    base = pushscene(393,412,.462,6,63,"min",12,False); mark = push(12,"min"); assert base.count("</g></svg>") == 1
    # drop the figure from the base scene, then add the frames
    cutat = base.rindex(fill("M330,725 H560 L470,752 H230Z", "#5E7D75", 'opacity=".7"')) + len(fill("M330,725 H560 L470,752 H230Z", "#5E7D75", 'opacity=".7"'))
    sc = base[:cutat] + "".join(f'<g class="fr" style="display:{"inline" if i==0 else "none"}">{push(t,"min")}</g>' for i,t in enumerate(fr)) + "</g></svg>"
    print_ = svg(393,430,"0 0 393 430",mountains(393,430,6))
    html = f'''<!doctype html><html lang="zh"><meta charset="utf-8"><title>v2 motion</title><style>{CSS}
body{{background:{MIST};padding:40px;display:flex;gap:48px;flex-wrap:wrap}}.box{{width:393px}}.box>.s{{position:relative;height:430px;overflow:hidden;background:#C9D7D0}}p{{font-size:20px;margin-top:14px;line-height:30px}}button{{font:600 22px "PingFang SC";height:60px;padding:0 24px;margin-top:14px;border:0;border-radius:18px;background:{PINE};color:#fff}}
.rg5{{transform-box:fill-box}}.go .rg5{{animation:press .9s cubic-bezier(.2,.8,.2,1) .25s both}}@keyframes press{{0%{{transform:translateY(70px);opacity:0}}70%{{transform:translateY(-3px);opacity:1}}100%{{transform:none;opacity:1}}}}
@media (prefers-reduced-motion:reduce){{.go .rg5{{animation:none}}}}</style>
<div class="box"><div class="s">{sc}</div><p><b id="cue">慢慢靠近</b><br>靠近 2 秒，停半秒，推开 2 秒，停半秒</p></div><div class="box"><div class="s go" id="pr">{print_}</div><p><b>今天这重山</b><br>0.9 秒从下往上印进去，只动这一层</p><button onclick="pr.classList.remove('go');void pr.offsetWidth;pr.classList.add('go')">再看一次</button></div>
<script>const F=[...document.querySelectorAll('.fr')],N=F.length-1,cue=document.getElementById('cue'),pr=document.getElementById('pr');let last=0,t0=performance.now();const still=matchMedia('(prefers-reduced-motion:reduce)').matches;
function step(t){{let s=((t-t0)/1000)%5,k,c;if(s<2){{k=s/2;c='慢慢靠近'}}else if(s<2.5){{k=1;c='停一下'}}else if(s<4.5){{k=1-(s-2.5)/2;c='慢慢推开'}}else{{k=0;c='停一下'}}
const i=Math.round(k*N);if(i!==last){{F[last].style.display='none';F[i].style.display='inline';last=i}}if(cue.textContent!==c)cue.textContent=c;requestAnimationFrame(step)}}if(!still)requestAnimationFrame(step);</script></html>'''
    open(os.path.join(OUT, "v2_motion.html"), "w").write(html)
if __name__ == "__main__":
    motion(); m = os.path.join(OUT, "v2_motion.html")
    A = page("v2_icon_mountain", f'<style>body{{background:#fff!important}}svg{{border-radius:0!important}}</style>{icon("A",512)}', 512, 512, 2)
    shot([style_board(), character_sheet(), A, (m, "/tmp/motion.png", 940, 700, 1)], 4)
