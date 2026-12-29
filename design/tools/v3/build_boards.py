#!/usr/bin/env python3
"""Overview board, identity board, app icons, iPhone SE fit check."""
import subprocess, tempfile, re
from build_mockups import *
from shot import CHROME
WM = f"font-family:'PingFang SC';font-weight:600;-webkit-text-stroke:.045em {NAVY}"
def ph(n, s): f, t, bg = SCREENS[n]; return f'<div style="width:{415*s:.0f}px;height:{874*s:.0f}px;flex:none"><div style="transform:scale({s});transform-origin:0 0;width:415px">{phone(f(), t, bg)}</div></div>'
def cap(n, t, d, s): return f'<div style="flex:none">{ph(n, s)}<div style="font-size:19px;font-weight:600;margin-top:20px">{t}</div><div class="soft" style="font-size:15px;line-height:1.5;margin-top:3px;width:{415*s:.0f}px">{d}</div></div>'

def icon(k, px, r=True):
    if k == "mug": g = (f'<rect width="1024" height="1024" fill="{BLUE}"/><g transform="translate(118,128) scale(2.12)">{mug("","","",False)}</g>'
                        f'<text x="488" y="694" text-anchor="middle" font-size="330" font-family="PingFang SC" font-weight="600" stroke="{NAVY}" stroke-width="15" fill="{NAVY}">朗</text>')
    elif k == "chair": g = f'<rect width="1024" height="1024" fill="{LEAF}"/><circle cx="512" cy="512" r="372" fill="#fff"/><clipPath id="c{px}"><circle cx="512" cy="512" r="372"/></clipPath><g clip-path="url(#c{px})"><rect y="742" width="1024" height="300" fill="{SUN}"/></g><g transform="translate(-84,-232) scale(1.36)"><g transform="translate(202,-2)">{chair(150)}</g></g>'
    else: g = f'<rect width="1024" height="1024" fill="{SUN}"/><circle cx="512" cy="512" r="390" fill="#F9FBFC"/><clipPath id="p{px}"><circle cx="512" cy="512" r="390"/></clipPath><g clip-path="url(#p{px})"><path d="M250,1024 C250,760 360,690 480,690 C640,690 720,800 730,1024Z" fill="{LEAF}"/><g transform="translate(470,712) scale(3.05)">{head((0,0),0,"curl")}</g></g>'
    return f'<svg width="{px}" height="{px}" viewBox="0 0 1024 1024" style="border-radius:{px*.225 if r else 0}px;flex:none">{g}</svg>'

def overview():
    s = .8
    a = cap("01_elder_home","长辈首页","只有一件事：开始练。",s)+cap("02_workout_player","跟练","动作名和倒计时最大，站远也能看。",s)+cap("03_checkin_done","练完","搪瓷缸上印着这个月的次数。",s)+cap("07_elder_consent","长辈同意","接上家人，长辈只点这一次。",s)
    b = cap("06_invite_elder","邀请长辈","子女这边做完所有设置。",s)+cap("04_family_overview","家人总览","第一句话就是答案。",s)+cap("05_elder_detail","长辈详情","一列是一次训练，上下对照。",s)
    note = f'''<div style="width:332px;flex:none;padding-top:8px"><div style="{WM};font-size:92px;line-height:1;color:{NAVY}">硬朗</div><div style="font-size:20px;font-weight:600;margin-top:20px;line-height:1.5">长辈在家练力量，<br>家人看得见。</div>
<div class="soft" style="font-size:16px;line-height:1.75;margin-top:22px">视觉来自长辈熟悉的搪瓷：<br>白瓷面，蓝边，结实，耐用。</div>
<div class="r" style="gap:14px;margin-top:30px">{icon("mug",96)}{icon("chair",96)}{icon("portrait",96)}</div>
<div class="r" style="gap:9px;margin-top:34px">{"".join(mark(k,42,c) for k,c in zip(P6,"张王李陈赵周"))}</div>
<div class="soft" style="font-size:16px;line-height:1.7;margin-top:14px">六种花窗形状认人，不预设爸爸或妈妈，也不预设颜色。</div></div>'''
    return f'''<div style="padding:64px 70px"><div class="r" style="gap:46px;align-items:flex-start">{a}</div><div style="height:58px"></div><div class="r" style="gap:46px;align-items:flex-start">{b}{note}</div></div>'''

def identity():
    sw = lambda c, n, u, dark=True: f'<div style="flex:1;background:{c};color:{"#fff" if dark else INK};height:168px;padding:16px;display:flex;flex-direction:column;justify-content:flex-end"><div style="font-size:19px;font-weight:600">{n}</div><div class="din" style="font-size:18px">{c.upper()}</div><div style="font-size:14px;margin-top:3px">{u}</div></div>'
    H = lambda t: f'<div style="font-size:24px;font-weight:600;margin:52px 0 18px">{t}</div>'
    pose = lambda f, u, who, n: f'<div style="flex:1"><svg width="100%" viewBox="60 20 680 725">{rect(60,725,680,10,"#B9CEE3",0)}{f(u,who)}</svg><div style="text-align:center;font-size:17px;margin-top:8px">{n}</div></div>'
    pal = "".join(sw(*x) for x in [(NAVY,"缸沿蓝","主按钮、描边、数字"),(BLUE,"搪瓷蓝","箭头、图标底色"),(SKY,"晴天","正在动",False),(REST,"歇脚黄","停下来、值得留意",False),(PAGE,"瓷白","页面底色",False),(SUN,"日头","只用在插画",False),(LEAF,"松针","插画、完成勾"),(WOOD,"木头","椅子、桌子",False),(RED,"警示红","只用于不舒服和 120")])
    shapes = "".join(f'<div style="flex:1;text-align:center"><div class="r" style="justify-content:center">{mark(k,84,c)}</div><div style="font-size:18px;font-weight:600;margin-top:12px">{n}</div><div class="din soft" style="font-size:17px">{P6[k]}</div><div class="r" style="justify-content:center;margin-top:8px">{mark(k,18)}</div></div>' for k,c,n in zip(P6,"张王李陈赵周",["方窗","月窗","海棠窗","菱窗","六角窗","叶窗"]))
    ics = "".join(f'<div><div class="r" style="gap:16px;align-items:flex-end">{icon(k,200)}{icon(k,60)}{icon(k,29)}</div><div style="font-size:18px;font-weight:600;margin-top:14px">{n}</div><div class="soft" style="font-size:15px;margin-top:2px">{d}</div></div>' for k,n,d in [("mug","A 搪瓷缸（推荐）","熟悉，结实，和练完页呼应"),("chair","B 月窗里的椅子","第一个动作就是椅子起立，小尺寸偏细"),("portrait","C 月窗里的人","亲切，但小尺寸细节多")])
    return f'''<div style="padding:60px 70px;background:#fff;height:100%"><div class="r sp" style="align-items:flex-end"><div style="{WM};font-size:112px;line-height:1;color:{NAVY}">硬朗</div><div style="font-size:21px;line-height:1.6;text-align:right">搪瓷的结实，花窗的分寸，广播体操挂图的清楚。</div></div>
{H("App 图标")}<div class="r sp">{ics}</div>{H("颜色")}<div class="r" style="border-radius:22px;overflow:hidden;box-shadow:inset 0 0 0 1px #D5DBE3">{pal}</div>
{H("认人的形状和颜色")}<div class="r">{shapes}</div>
{H("插画")}<div class="r" style="gap:18px">{pose(sit,0,"lan","椅子起立")}{pose(push,1,"guo","推墙俯卧撑")}{pose(row,1,"zhen","单手划船")}{pose(hinge,1,"lan","屁股向后推")}{pose(heel,1,"guo","扶稳踮脚")}</div>
{H("字体")}<div class="r sp" style="align-items:flex-end"><div><div style="font-size:56px;font-weight:600;line-height:1.15">推墙俯卧撑</div><div class="soft" style="font-size:16px;margin-top:6px">中文：苹方 Semibold，动作名 56</div></div><div><div class="din" style="font-size:92px;line-height:.9;color:{NAVY}">0123456789</div><div class="soft" style="font-size:16px;margin-top:12px">数字：DIN Alternate Bold，倒计时 120 起</div></div><div><div style="font-size:28px;font-weight:600">身体挺直，慢慢推</div><div style="font-size:24px;margin-top:6px">下一个：单手划船</div><div class="soft" style="font-size:16px;margin-top:8px">要点 28，说明 24，长辈端最小 20</div></div></div></div>'''

def overflow(name):
    """Report any element whose box leaves the phone screen or whose content is clipped."""
    p = os.path.join(TMP, name+".html"); js = '''<script>addEventListener("load",()=>{let o=[];document.querySelectorAll(".scr").forEach((s,i)=>{let b=s.getBoundingClientRect();if(s.scrollHeight>s.clientHeight+1)o.push(i+" scroll "+s.scrollHeight+">"+s.clientHeight);
s.querySelectorAll("div:not(.bar):not(.isl)").forEach(e=>{let r=e.getBoundingClientRect();if(r.right>b.right+1||r.left<b.left-1)o.push(i+" wide "+e.textContent.slice(0,14));if(e.classList.contains("f")&&e.scrollHeight>e.clientHeight+2&&e.textContent)o.push(i+" squeezed "+e.textContent.slice(0,14)+" "+e.scrollHeight+">"+e.clientHeight)})});document.title="RESULT "+(o.join(" ; ")||"ok")})</script>'''
    q = p.replace(".html", "_chk.html"); open(q, "w").write(open(p).read()+js)
    with tempfile.TemporaryDirectory() as t:
        d = subprocess.run([CHROME,"--headless=new","--disable-gpu","--allow-file-access-from-files",f"--user-data-dir={t}","--window-size=2200,1200","--dump-dom","file://"+q],capture_output=True,text=True,timeout=50).stdout
    os.remove(q); return name, re.search(r"<title>(.*?)</title>", d).group(1)

if __name__ == "__main__":
    se = "".join(phone(SCREENS[n][0](True), "9:41", SCREENS[n][2], True) for n in ("01_elder_home","02_workout_player","03_checkin_done","07_elder_consent"))
    jobs = [page("00_overview", overview(), 1610, 1715, 2), page("08_identity", identity(), 1610, 1835, 2, "#fff"),
            page("check_iphone_se", f'<div class="r" style="gap:24px;padding:24px;background:#8793A5">{se}</div>', 1620, 715, 1.5),
            ] + [page("icon_"+k, icon(k, 1024, False), 1024, 1024, 1) for k in ("mug","chair","portrait")]
    for r in shot(jobs): print(r)
    from concurrent.futures import ThreadPoolExecutor
    with ThreadPoolExecutor(3) as ex:
        for r in ex.map(overflow, list(SCREENS)+["check_iphone_se"]): print(*r)
