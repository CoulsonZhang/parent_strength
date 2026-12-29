#!/usr/bin/env python3
"""Round 8 boards and icons. python3 tools/v8/boards.py [overview|chars|ba|icons|se]"""
from ui import *
import art2 as A2
H = lambda t, s=62: f'<div class="song" style="font-size:{s}px;line-height:1.2">{t}</div>'
SUB = lambda t, s=24: f'<div style="font-size:{s}px;line-height:1.5;color:{SOFT};margin-top:8px">{t}</div>'
def svg(w, h, vb, b, st="", d=1.0): return f'<svg width="{w}" height="{h}" viewBox="{vb}" style="{st}">{alldefs(d)}{b}</svg>'
PANE = f'<path d="{pane()}" fill="{SUN}"/>'
CLEAN = lambda s: s.replace("<!--near-->", "")

def overview():
    rows = [("第一次打开，回到首页，开练前检查", 0), ("不舒服就休息，跟练，打卡", 7), ("打卡、练完、日历、设置、家人", 14)]; o = ""
    for t, k in rows:
        o += f'<div style="margin-top:70px">{H(t,46)}</div><div class="r" style="gap:36px;margin-top:30px;align-items:flex-start">' + "".join(
            f'<div>{phone(f(),tm,b)}<div class="w" style="font-size:26px;margin:24px 0 0 8px">{int(n[:2])}　{a}</div><div class="soft" style="font-size:20px;margin:4px 0 0 8px">{d}</div></div>' for n, f, tm, b, a, d in SCREENS[k:k+7]) + '</div>'
    W, h = 7*411+6*36+160, 3800
    return page("00_overview", f'<div style="padding:80px"><div class="r sp"><div>{H("硬朗，全部界面",84)}{SUB("搪瓷做界面，山与光做插画，人物第三版。共 21 屏。",30)}</div>{icon("a",190)}</div>{o}</div>', W, h, 1.5)

def chars():
    fig = "".join(f'<div style="width:392px"><div style="border-radius:26px;overflow:hidden;background:#DDE8EA">{svg(392,690,"30 92 372 {}".format(round(372*690/392)),rect(-50,FLOOR-2,600,300,"#CFDCDD")+CLEAN(ease(w)))}</div><div class="w" style="font-size:28px;margin-top:16px">{i+1}　{NAMES[w][0]}</div><div class="soft" style="font-size:21px;margin-top:2px">{NAMES[w][1]}</div></div>' for i, w in enumerate(ORDER))
    face = "".join(f'<div style="width:196px;height:196px;border-radius:50%;overflow:hidden;background:{SUN if i%2 else "#DDE8EA"}">{svg(196,196,"135 118 142 142",CLEAN(ease(w)))}</div>' for i, w in enumerate(ORDER))
    sit = "".join(f'<div style="border-radius:26px;overflow:hidden;border:5px solid {JI}">{svg(392,400,"66 224 440 {}".format(round(440*400/392)),wall()+PANE+shadow(280,150,FLOOR+9)+chair(124)+CLEAN(sitting(w,199)))}</div>' for i, w in enumerate(["lan","guo","qiang","zhen"]))
    ex_ = ""
    for k, (w, t) in enumerate(zip(["min","song","yue","bo","zhen","guo"], ["椅子起立","推墙俯卧撑","单手划船","屁股向后推","扶稳踮脚","提重站立"])):
        pr = "".join(f'<div style="width:268px;height:360px;overflow:hidden">{svgbox(*(lambda b,vb:(b,vb))(*expic(k,e,w)),"","xMidYMax meet")}</div>' for e in (0, 1))
        ex_ += f'<div><div class="plate r" style="overflow:hidden;width:544px">{pr}</div><div class="w" style="font-size:26px;margin-top:12px">{t}</div></div>'
    return page("characters_v3", f'''<div style="padding:80px 72px">{H("八位人物，第三版",76)}{SUB("半侧身，看着您。肩是松的，重心在一条腿上，八个人八种站法。",28)}
<div style="display:grid;grid-template-columns:repeat(4,392px);gap:44px 32px;margin-top:46px">{fig}</div><div style="margin-top:72px">{H("近看",46)}</div><div class="r" style="gap:13px;margin-top:24px">{face}</div>
<div style="margin-top:72px">{H("坐下歇着",46)}</div><div class="r" style="gap:32px;margin-top:24px">{sit}</div><div style="margin-top:72px">{H("六个动作，左边开始，右边用力",46)}</div><div style="display:grid;grid-template-columns:repeat(3,544px);gap:36px 16px;margin-top:24px">{ex_}</div></div>''', 1816, 3950, 1.6)

def ba():
    old = {"min": "min", "guo": "guo", "yue": "yue", "bo": "bo"}
    def pr(a, b, t, cap):
        return f'<div><div class="r" style="gap:14px"><div style="overflow:hidden;border-radius:22px;background:#D5DED9">{a}</div><div style="overflow:hidden;border-radius:22px;border:5px solid {JI};background:#DDE8EA">{b}</div></div><div class="w" style="font-size:27px;margin-top:16px">{t}</div><div style="font-size:22px;line-height:1.5;color:{SOFT};margin-top:4px;width:760px">{cap}</div></div>'
    w, h = 376, 420
    O = lambda b, vb: svg(w, h, vb, b, "", .9); N = lambda b, vb: svg(w-10, h-10, vb, CLEAN(b))
    P_ = [pr(O(A2.stand("min"), "120 90 190 212"), N(ease("min"), "112 116 190 218"), "脸：从侧面转过来", "旧脸只有半张，一只眼，不看人。新脸两只眼都在，朝着您。"),
          pr(O(A2.stand("guo"), "120 90 190 212"), N(ease("guo"), "112 116 190 218"), "细节：全脸一样简单", "旧脸的鼻唇、下颌画得像真人，眼睛却是符号，两边对不上。新脸五官都用同一种软线。"),
          pr(O(A2.stand("yue"), "-10 95 440 640"), N(ease("yue"), "0 95 440 640"), "站姿：重心放到一条腿上", "旧的像量身高，左右一样直。新的胯偏一点，一条腿松开，头微微歪。"),
          pr(O(A2.stand("bo",3), "-10 95 440 640"), N(ease("bo"), "0 95 440 640"), "手：有事做", "旧的手悬在半空握拳。新的摇着蒲扇，另一只手背在身后。"),
          pr(O(A2.chair(170)+A2.sit("min"), "120 205 440 530"), N(chair(124)+sitting("min",199), "80 205 440 530"), "坐姿：靠着，捧杯水", "旧的坐得像等叫号。新的背靠椅子，两脚前后放。"),
          pr(O(rect(664,0,300,725,"#A9C0B7")+A2.push(22), "250 110 470 625"), N(rect(PW,0,300,725,"#A9C0C6")+push(1,"min"), "230 110 470 640"), "练的时候：身体照样准，脸不紧绷", "动作仍是严格侧面，关节看得清。只把头转过来。")]
    return page("characters_before_after", f'<div style="padding:80px 72px">{H("人物，改前和改后",76)}{SUB("每组左边是第二版，右边蓝框是第三版。",28)}<div style="display:grid;grid-template-columns:repeat(2,776px);gap:56px 56px;margin-top:48px">{"".join(P_)}</div></div>', 1752, 2140, 1.6)

# ---------- icon ----------
def bigmug(art, body="#FAF9F3", rim=JI):
    """Mug for the icon, 1024 grid. Straight sides, thick rolled rim, print fired onto the wall, one chip."""
    d = "M206,300 C208,470 218,640 230,792 C233,832 258,850 296,854 C400,866 520,866 624,854 C662,850 687,832 690,792 C702,640 712,470 714,300Z"; hd_ = "M690,412 C866,376 900,690 672,692"
    s = fill("M150,858 C300,900 700,900 860,850 C900,838 880,812 820,812 L200,812 C150,820 110,846 150,858Z", "#0E2244", 'opacity=".30"')
    s += ln(hd_, rim, 88) + ln(hd_, body, 50) + ln("M700,432 C830,410 850,560 806,622", "#FFFFFF", 12, .9) + ln("M700,676 C770,674 812,646 834,600", mix(body, "#6F8AA3", .5), 14, .8)
    s += f'<clipPath id="bm{id(art)}"><path d="{d}"/></clipPath><path d="{d}" fill="{body}"/><g clip-path="url(#bm{id(art)})">{art}<path d="M190,280 H282 C282,480 292,680 312,880 H190Z" fill="#33506F" opacity=".20"/><path d="M640,360 C638,520 632,650 624,752" fill="none" stroke="#fff" stroke-width="20" stroke-linecap="round" opacity=".85"/><path d="M200,806 C360,838 560,838 720,806 V880 H200Z" fill="{rim}"/></g>'
    s += f'<ellipse cx="460" cy="300" rx="272" ry="70" fill="{rim}"/><ellipse cx="460" cy="296" rx="232" ry="46" fill="#B9C8D2"/><path d="M230,302 C300,262 620,262 690,302 C660,352 260,352 230,302Z" fill="#8FA5B6"/><path d="M246,316 C330,292 590,292 674,316 C620,350 300,350 246,316Z" fill="#DDE6E8"/>'
    s += ln("M214,280 C250,248 330,234 400,232", "#7F9CC6", 10, .9) + f'<path d="M334,790 q14,-20 34,-4 q8,20 -10,26 q-26,2 -24,-22Z" fill="{rim}"/>'
    return s
def icon_art(k):
    if k == "a":
        m = f'<g transform="translate(190,330)"><svg width="540" height="500" viewBox="0 0 540 500"><circle cx="346" cy="176" r="80" fill="#EDB85A"/>{ridge(540,330,[(120,150),(400,120)],("#8FB0AA","#EBDDB0","#B6CBC5"),5,520,10,4)}{ridge(540,440,[(236,260)],("#24504C","#BC452A","#5E867E"),6,540,14,5)}</svg></g>'
        return rect(0,0,1024,1024,"#1F4A86") + fill("M560,0 H1024 V1024 H140Z", "#28589A") + rect(0,770,1024,254,"#163461") + bigmug(m)
    if k == "b":
        t = f'<text x="452" y="722" text-anchor="middle" font-family="Songti SC" font-weight="900" font-size="350" fill="{JI}">朗</text>'
        return rect(0,0,1024,1024,"#F3DFA9") + '<circle cx="640" cy="330" r="250" fill="#FFF6DA"/>' + rect(0,770,1024,254,"#B9643F") + rect(0,770,1024,14,"#D98A5E") + bigmug(t)
    return rect(0,0,1024,1024,"#CFE0E3") + fill("M600,0 H1024 V780 H200Z", "#F7E4B6") + rect(0,770,1024,254,"#8A5A3B") + rect(0,770,1024,14,"#C98F56") + bigmug(rect(0,700,1024,60,JI) + rect(0,672,1024,10,JI))
def icon(k, s): return f'<svg width="{s}" height="{s}" viewBox="0 0 1024 1024" style="border-radius:{s*.225:.0f}px;flex:none">{alldefs(.5)}{icon_art(k)}</svg>'
def icons():
    J = [page(f"icon_{k}", f'<svg width="1024" height="1024" viewBox="0 0 1024 1024">{alldefs(.5)}{icon_art(k)}</svg>', 1024, 1024, 1) for k in "abc"]
    T = [("a","山缸，推荐","缸上烧着一座山，和练完页同一幅画。"), ("b","朗字缸","有字，最好认；缩小后笔画会糊。"), ("c","蓝边缸","最干净，最像老缸子；也最像喝水提醒。")]
    b = "".join(f'<div style="width:470px">{icon(k,440)}<div class="r" style="gap:26px;margin-top:30px;align-items:flex-end">{icon(k,120)}{icon(k,80)}{icon(k,58)}{icon(k,29)}</div><div class="w" style="font-size:32px;margin-top:26px">{t}</div><div style="font-size:23px;line-height:1.5;color:{SOFT};margin-top:4px;width:430px">{d}</div></div>' for k, t, d in T)
    return J + [page("icon_board", f'<div style="padding:72px">{H("图标，三个搪瓷缸",72)}{SUB("下面一排是 120、80、58、29 点的实际大小。",26)}<div class="r" style="gap:36px;margin-top:44px;align-items:flex-start">{b}</div></div>', 1626, 1080, 2)]
def se():
    n = [x for x in SCREENS if x[0][:2] not in ("01","02","20","21")]
    return page("check_iphone_se", f'<div style="padding:40px;display:grid;grid-template-columns:repeat(6,375px);gap:30px">{"".join(phone(f(True),t,b,True) for _,f,t,b,*_ in n)}</div>', 2480, 2160, 1)
if __name__ == "__main__":
    a = sys.argv[1:]; F = {"overview": overview, "chars": chars, "ba": ba, "icons": icons, "se": se}; J = []
    for k, f in F.items():
        if not a or k in a: r = f(); J += r if isinstance(r, list) else [r]
    shot(J, 4)
    from PIL import Image, ImageChops
    for _, png, w, h, k in J:            # trim empty space under the boards
        if "icon_a" in png or "icon_b." in png or "icon_c" in png: continue
        im = Image.open(png); y = ImageChops.difference(im, Image.new("RGB", im.size, im.getpixel((2, 2)))).getbbox()[3]; im.crop((0, 0, im.width, min(im.height, y+round(70*k)))).save(png)
