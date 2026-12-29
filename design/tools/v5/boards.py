#!/usr/bin/env python3
"""Round 5 boards: overview, identity, characters, applied, before/after, SE check, icon. Then layout and contrast checks."""
import subprocess, tempfile, re
from concurrent.futures import ThreadPoolExecutor
from screens import *
from shot import CHROME
WM = f"font-family:'PingFang SC';font-weight:600;letter-spacing:.02em;color:{COBALT}"
def sc(html, s, w=411, h=870): return f'<div style="width:{w*s:.0f}px;height:{h*s:.0f}px;flex:none"><div style="transform:scale({s});transform-origin:0 0;width:{w}px">{html}</div></div>'
def cap(n, t, d, s=.8, **k):
    f, tm, bg = SCREENS[n]; return f'<div style="flex:none">{sc(phone(f(**k), tm, bg), s)}<div class="w" style="font-size:21px;margin-top:20px">{t}</div><div class="soft" style="font-size:16px;line-height:1.5;margin-top:3px;width:{411*s:.0f}px">{d}</div></div>'
def icon(px, r=True, small=False):
    g = (f'<rect width="1024" height="1024" fill="{BLUE}"/><rect y="806" width="1024" height="218" fill="{SUN}"/><g transform="translate(104,112) scale(2.08)">{mug("","","",False,shadow=False)}</g>'
         f'<text x="462" y="660" text-anchor="middle" font-size="{400 if small else 356}" font-family="PingFang SC" font-weight="600" fill="{COBALT}">朗</text>')
    return f'<svg width="{px}" height="{px}" viewBox="0 0 1024 1024" style="border-radius:{px*.225 if r else 0}px;flex:none">{g}</svg>'
def full(who, mode=0, h=440): return f'<svg height="{h}" viewBox="62 50 300 690" style="overflow:visible;margin:0 auto"><rect x="82" y="725" width="230" height="9" rx="4" fill="{GROUND}"/>{stand(who,mode)}</svg>'

def overview():
    a = cap("01_elder_home","长辈首页","一个大按钮：开始练。")+cap("02_workout_player","跟练","动作名和倒计时最大，图比上一版大。")+cap("03_checkin_done","练完","缸子上是这个月练过的次数。")+cap("09_character_pick","选人物","八位里挑一位，以后随时能换。")
    b = cap("07_elder_consent","长辈同意","先让长辈看到，家人会看到什么。")+cap("04_family_overview","家人总览","第一句就是答案，只看练没练。")+cap("05_elder_detail","长辈详情","看每周次数，也看这个月哪天练过。")
    note = f'''<div style="width:328px;flex:none;padding-top:10px"><div style="{WM};font-size:104px;line-height:1">硬朗</div><div class="w" style="font-size:22px;margin-top:22px;line-height:1.5">长辈在家练力量，<br>家人看得见。</div>
<div style="margin-top:34px">{icon(132)}</div><div style="display:grid;grid-template-columns:repeat(4,1fr);gap:6px 0;margin-top:38px;width:328px">{"".join(f'<svg width="82" height="152" viewBox="72 50 270 690">{stand(w,0)}</svg>' for w in ORDER)}</div></div>'''
    return f'<div style="padding:64px 70px"><div class="r" style="gap:46px;align-items:flex-start">{a}</div><div style="height:60px"></div><div class="r" style="gap:46px;align-items:flex-start">{b}{note}</div></div>'

H = lambda t, m=56: f'<div class="w" style="font-size:26px;margin:{m}px 0 20px">{t}</div>'
def characters():
    # modes: 0 relaxed, 1 hand on hip, 2 holding a weight, 3 holding a mug
    modes = dict(lan=3, guo=0, min=1, qiang=0, yue=2, song=1, zhen=0, bo=2)
    top = "".join(f'<div style="flex:1;text-align:center">{full(w,modes[w])}<div class="w" style="font-size:19px;margin-top:14px">{i}　{CAST[w]["n"].split("，")[0]}</div><div class="soft" style="font-size:16px;margin-top:2px">{CAST[w]["n"].split("，")[1]}</div><div class="soft" style="font-size:16px">{CAST[w]["role"]}</div></div>' for i, w in enumerate(ORDER,1))
    same = "".join(f'<svg style="flex:1" viewBox="100 170 470 570"><rect x="60" y="725" width="560" height="9" fill="{GROUND}"/>{hinge(1,w).replace(arrow((225,440),(105,440)),"")}</svg>' for w in ORDER)
    pic = lambda i, k: f'<svg style="flex:1" viewBox="{POSES[i][2]} 22 {POSES[i][3]} 723"><rect x="-300" y="725" width="1800" height="20" fill="{GROUND}"/>{POSES[i][1](k, ORDER[(i*3+2)%8])}</svg>'
    six = "".join(f'<div style="flex:1"><div class="r" style="gap:4px;overflow:hidden">{pic(i,0)}{pic(i,1)}</div><div class="w" style="font-size:19px;text-align:center;margin-top:12px">{POSES[i][0]}</div></div>' for i in range(6))
    return f'''<div style="padding:60px 70px;background:#fff;height:100%"><div class="w" style="font-size:52px;line-height:1.2">八位可选的人物</div><div class="soft" style="font-size:21px;margin-top:8px">长辈自己挑一位。首页是这位，示范动作的也是这位。</div>
<div class="r" style="margin-top:34px;align-items:flex-start">{top}</div>{H("同一个姿势，换谁动作都不变")}<div class="r" style="gap:6px">{same}</div>{H("六个动作，左边开始，右边用力")}<div style="display:grid;grid-template-columns:repeat(3,1fr);gap:34px 30px;align-items:end">{six}</div></div>'''
def applied():
    a = cap("01_elder_home","白短发，蓝 Polo 衫","称呼设成“王老师”。",.8,who="guo",name="王老师")+cap("02_workout_player","同一位示范推墙","",.8,who="guo")
    b = cap("01_elder_home","马尾发带，橙色运动衣","默认称呼，只说“您”。",.8,who="yue")+cap("02_workout_player","同一位示范划船","",.8,who="yue",p=2,sec="16",tip="背挺平，手肘往后拉",nxt="屁股向后推")
    return f'<div style="padding:60px 70px"><div class="r" style="gap:46px;align-items:flex-start">{a}{b}</div></div>'
def beforeafter():
    im = lambda p: f'<img src="file://{p}" style="width:355px;display:block">'
    old = lambda n: im(os.path.join(OUT,"round4",n+".png")); new = lambda n: im(os.path.join(OUT,n+".png"))
    col = lambda n, t: f'<div><div class="w" style="font-size:22px;text-align:center;margin-bottom:4px">{t}</div><div class="r">{old(n)}{new(n)}</div><div class="r soft" style="font-size:18px;text-align:center"><div style="flex:1">第 4 轮</div><div style="flex:1">第 5 轮</div></div></div>'
    return f'<div style="padding:44px 50px;display:grid;grid-template-columns:1fr 1fr;gap:44px 70px">{col("01_elder_home","首页")}{col("02_workout_player","跟练")}{col("03_checkin_done","练完")}{col("04_family_overview","家人总览")}</div>'
def identity():
    sw = lambda c, n, u, dark=True: f'<div style="flex:1;background:{c};color:{"#fff" if dark else INK};height:168px;padding:14px;display:flex;flex-direction:column;justify-content:flex-end"><div class="w" style="font-size:19px">{n}</div><div class="din" style="font-size:18px">{c.upper()}</div><div style="font-size:14px;margin-top:3px">{u}</div></div>'
    pal = "".join(sw(*x) for x in [(COBALT,"缸沿蓝","按钮、粗边、数字"),(INK,"墨","正文"),(BLUE,"搪瓷蓝","箭头、图标底"),(SKY,"晴天","正在动",False),(REST,"歇脚黄","停下来",False),(PAGE,"瓷白","页面底色",False),(SUN,"日头","哑铃、太阳",False),(LEAF,"松针","完成勾"),(WOOD,"木头","桌椅",False),(RED,"警示红","不舒服和 120")])
    shapes = "".join(f'<div style="flex:1;text-align:center"><div class="r" style="justify-content:center">{mark(k,80,c)}</div><div class="w" style="font-size:18px;margin-top:12px">{n}</div></div>' for k,c,n in zip(P6,"张王李陈赵周",["方窗","月窗","海棠窗","菱窗","六角窗","叶窗"]))
    ics = "".join(f'<div style="text-align:center;width:110px"><div class="r" style="justify-content:center">{ic(k,46,COBALT)}</div><div style="font-size:16px;margin-top:10px">{n}</div></div>' for k,n in [("pause","暂停"),("skip","跳过"),("cal","日历"),("gear","设置"),("phone","电话"),("sound","听一听"),("yes","完成"),("lock","不公开"),("link","分享"),("back","返回"),("plus","添加")])
    return f'''<div style="padding:60px 70px;background:#fff;height:100%"><div class="r sp"><div><div style="{WM};font-size:128px;line-height:1">硬朗</div><div style="font-size:22px;margin-top:18px">长辈在家练力量，家人看得见。</div></div><div class="r" style="gap:24px;align-items:flex-end">{icon(220)}{icon(60)}{icon(29,small=True)}</div></div>
{H("颜色")}<div class="r" style="border-radius:24px;overflow:hidden;box-shadow:inset 0 0 0 1px #D5DBE3">{pal}</div>{H("图标")}<div class="r sp">{ics}</div>{H("认人的形状和颜色")}<div class="r">{shapes}</div>
{H("字号，长辈端")}<div class="r sp" style="align-items:flex-end"><div><div class="din" style="font-size:160px;line-height:.9;color:{COBALT}">28</div><div class="soft" style="font-size:16px;margin-top:12px">倒计时 160，DIN Alternate</div></div><div><div class="w" style="font-size:56px;line-height:1.15">推墙俯卧撑</div><div class="soft" style="font-size:16px;margin-top:8px">动作名 56</div></div><div><div class="w" style="font-size:38px;line-height:1.2">上午好</div><div class="soft" style="font-size:16px;margin-top:8px">标题 36 至 42</div></div><div><div class="w" style="font-size:28px;line-height:1.3">身体挺直，慢慢推</div><div style="font-size:24px;margin-top:4px">下一个：单手划船</div><div class="soft" style="font-size:16px;margin-top:8px">要点 28，说明 24，日期 22</div></div></div></div>'''

SE = ["01_elder_home","02_workout_player","03_checkin_done","07_elder_consent","09_character_pick"]
def overflow(name):
    p = os.path.join(TMP, name+".html"); js = '''<script>addEventListener("load",()=>{let o=[];document.querySelectorAll(".scr").forEach((s,i)=>{let b=s.getBoundingClientRect(),z=b.width/s.offsetWidth;if(s.scrollHeight>s.clientHeight+1)o.push(i+" scroll "+s.scrollHeight);
let bs=[...s.querySelectorAll(".b")];bs.forEach(e=>{let r=e.getBoundingClientRect();if(r.bottom>b.bottom+1)o.push(i+" button off "+e.textContent);if(e.scrollWidth>e.clientWidth+1)o.push(i+" button text "+e.textContent)});
s.querySelectorAll("div:not(.bar):not(.isl)").forEach(e=>{if(e.closest("svg"))return;let r=e.getBoundingClientRect();if(e.textContent&&(r.right>b.right+1||r.left<b.left-1))o.push(i+" wide "+e.textContent.slice(0,14));if(e.classList.contains("f")&&e.classList.contains("c")&&e.scrollHeight>e.clientHeight+2)o.push(i+" squeezed "+e.textContent.slice(0,14)+" "+e.scrollHeight+">"+e.clientHeight)})});document.title="RESULT "+(o.join(" ; ")||"ok")})</script>'''
    q = p.replace(".html","_chk.html"); open(q,"w").write(open(p).read()+js)
    with tempfile.TemporaryDirectory() as t: d = subprocess.run([CHROME,"--headless=new","--disable-gpu","--allow-file-access-from-files",f"--user-data-dir={t}","--window-size=2200,1200","--dump-dom","file://"+q],capture_output=True,text=True,timeout=50).stdout
    os.remove(q); return name, re.search(r"<title>(.*?)</title>", d).group(1)
def cr(a, b):
    def L(c): v=[int(c[i:i+2],16)/255 for i in (1,3,5)]; v=[x/12.92 if x<=.03928 else ((x+.055)/1.055)**2.4 for x in v]; return .2126*v[0]+.7152*v[1]+.0722*v[2]
    x, y = sorted((L(a),L(b)),reverse=True); return (x+.05)/(y+.05)
if __name__ == "__main__":
    se = "".join(phone(SCREENS[n][0](True), "9:41", SCREENS[n][2], True) for n in SE)
    jobs = [page("00_overview", overview(), 1594, 1700, 2), page("08_identity", identity(), 1610, 1330, 2, "#fff"), page("11_characters", characters(), 1610, 1960, 2, "#fff"), page("12_characters_applied", applied(), 1594, 900, 2),
            page("13_round4_vs_5", beforeafter(), 1590, 1600, 1.5), page("check_iphone_se", f'<div class="r" style="gap:24px;padding:24px;background:#8793A5">{se}</div>', 2020, 715, 1.5), page("icon_mug", icon(1024, False), 1024, 1024, 1)]
    for r in shot(jobs): print(r)
    with ThreadPoolExecutor(3) as ex:
        for r in ex.map(overflow, list(SCREENS)+["check_iphone_se","12_characters_applied"]): print(*r)
    for n, a, b in [("white/cobalt","#FFFFFF",COBALT),("ink/page",INK,PAGE),("ink/sky",INK,SKY),("ink/rest",INK,REST),("ink/side wall",INK,SKY),("soft/page",SOFT,PAGE),("soft/sky",SOFT,SKY),("soft/rest",SOFT,REST),("soft/side wall",SOFT,SKY),("soft/day dot",SOFT,"#EEF2F6"),("cobalt/white",COBALT,"#FFFFFF"),("cobalt/sky",COBALT,SKY),("arrow/white",BLUE,"#FFFFFF"),("leaf/page",LEAF,PAGE),("line/white",LINE,"#FFFFFF"),("white/red","#FFFFFF",RED),("sky/rest",SKY,REST)]: print(f"{n} {cr(a,b):.1f}")
