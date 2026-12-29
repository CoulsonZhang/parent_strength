#!/usr/bin/env python3
"""Round 10 screens. python3 tools/v10/ui10.py [check]   Writes mockups/v3/. Style and figures come from tools/v8."""
import os, sys, re, json, subprocess, tempfile, concurrent.futures as cf
HERE = os.path.dirname(os.path.abspath(__file__)); TOOLS = os.path.dirname(HERE)
sys.path[:0] = [os.path.join(TOOLS, "v8")]
import ui as U
from ui import *
from shot import shot, CHROME
U.OUT = os.path.join(os.path.dirname(TOOLS), "mockups", "v3"); U.TMP = os.path.join(HERE, "html")

def home23(se=False): return home(se).replace("18 分钟，跟着做", "23 分钟，跟着数慢慢做")

# One rep of the chair stand: up 2, hold 1, down 4. 7 beats, one per second.
PARTS = [("站起", 2), ("停", 1), ("坐下", 4)]
def pace(beat, se):
    """beat: 0-6. Beats already counted are filled, the current one is larger and yellow."""
    s, i = "", 0
    for name, n in PARTS:
        live = i <= beat < i+n; cells = ""
        for k in range(n):
            cur, past = i+k == beat, i+k < beat
            st = f"background:{SUN};border:4px solid {JI};color:{JI}" if cur else f"background:{JI};border:3px solid {JI};color:#fff" if past else f"background:{PAPER};border:3px solid #8FA2B4;color:{SOFT}"
            cells += f'<div class="r din" style="flex:1;height:{44 if se else 52}px;justify-content:center;border-radius:14px;font-size:{26 if se else 30}px;{st}">{k+1 if n > 1 else ic("pause", 20)}</div>'
        s += f'<div style="flex:{n}"><div class="r" style="gap:5px">{cells}</div><div class="{"w" if live else "soft"}" style="font-size:20px;line-height:{24 if se else 30}px">{name}</div></div>'; i += n
    return f'<div class="r tc" style="gap:12px;align-items:flex-start;margin:0 -4px">{s}</div>'
def two_live(k, h, live, labs):
    p = lambda e: f'<div class="f c" style="width:50%"><div class="f">{svgbox(*expic(k,e,ME),"","xMidYMax meet")}</div><div class="w tc" style="font-size:22px;line-height:36px;background:{JI if e==live else PAPER};color:{"#fff" if e==live else INK};border-top:3px solid {JI}">{labs[e]}</div></div>'
    return f'<div class="plate r" style="height:{h}px;overflow:hidden;align-items:stretch;flex:none;margin:0 -6px">{p(0)}<div style="width:4px;background:{JI}"></div>{p(1)}</div>'
def work(beat):
    word, live = ("站起", 1) if beat < 2 else ("停一下", 1) if beat == 2 else ("慢慢坐下", 0)
    def f(se=False):
        return f'''<div class="px f c" style="padding-top:{2 if se else 8}px">{topbar("第 1 轮，第 1 个",0,6)}<div style="height:{6 if se else 14}px"></div>{two_live(0,218 if se else 282,live,("坐下","站起"))}
<div class="f c tc" style="justify-content:space-evenly"><div class="w" style="font-size:{26 if se else 30}px;line-height:1.2">椅子起立</div><div class="w" style="font-size:{62 if se else 78}px;line-height:1.12;color:{JI};white-space:nowrap">{word}</div>{pace(beat,se)}<div style="font-size:26px;line-height:1.25">第 3 次，共 8 次</div></div>{foot(se)}</div>'''
    return f

ASK = [("过了 69 岁",), ("心脏不好，或胸口痛过",), ("昏倒过，或头晕站不稳",), ("在吃血压药或心脏药",), ("骨头、关节有老毛病",), ("刚做过手术，或有大病",)]
def doctor(se=False):
    row = lambda t, last: f'<div class="r" style="min-height:{51 if se else 59}px;gap:13px;padding:0 14px;font-size:25px;font-weight:600;line-height:1.25;{"" if last else f"border-bottom:2px solid {LINE}"}"><i style="width:11px;height:11px;border-radius:6px;background:{JI};flex:none"></i>{t}</div>'
    return f'''<div class="px f c" style="padding-top:{2 if se else 10}px">{back()}{h1("这几条，您有没有？",36,f"margin-top:{8 if se else 18}px")}<div class="soft" style="font-size:24px;line-height:1.35;margin-top:{2 if se else 6}px">有一条，就先问医生再练</div>
<div class="plate" style="border-width:3px;margin-top:{8 if se else 18}px;overflow:hidden">{"".join(row(t[0], i==len(ASK)-1) for i, t in enumerate(ASK))}</div><div class="f"></div>
{btn("b2","有，至少一条",h=66 if se else 76,st="font-size:29px")}{btn("b2","一条都没有",h=66 if se else 76,st=f"font-size:29px;margin-top:{10 if se else 16}px")}</div>'''
def band(se, hs, h, vb): return f'<div style="flex:none;height:{hs if se else h}px;border-top:7px solid {JI};border-bottom:7px solid {JI}">{svgbox(home_room(ME,5,1), vb[0] if se else vb[1], "", "xMidYMin slice")}</div>'
VB = ("20 238 660 200", "30 210 600 400")
def asked(se=False):
    return f'''<div class="px c" style="flex:none;padding-top:{2 if se else 10}px">{back()}{h1("医生同意您<br>做力量练习了吗？",36,f"margin-top:{8 if se else 18}px")}<div class="soft" style="font-size:24px;line-height:1.45;margin-top:{4 if se else 10}px">就是在家用小哑铃、<br>扶着桌椅慢慢练</div></div>
<div class="f"></div>{band(se,150,262,VB)}<div class="f"></div><div class="px" style="flex:none">{btn("b2","还没问",h=66 if se else 76,st="font-size:29px")}{btn("b2","医生同意了",h=66 if se else 76,st=f"font-size:29px;margin-top:{12 if se else 16}px")}</div>'''
def askfirst(se=False):
    li = lambda t: f'<div class="r" style="gap:8px;font-size:23px;line-height:1.35;margin-top:{8 if se else 13}px;align-items:flex-start"><i style="width:11px;height:11px;border-radius:6px;background:{JI};flex:none;margin:11px 3px 0"></i><span>{t}</span></div>'
    return f'''<div class="px c" style="flex:none;padding-top:{8 if se else 22}px">{h1("先问医生，再开始",38)}<div style="font-size:24px;line-height:1.45;margin-top:{4 if se else 10}px">不急这几天。看医生时，<br>可以给医生看这几句：</div>
<div class="plate" style="margin-top:{10 if se else 20}px;padding:{6 if se else 10}px 10px {14 if se else 22}px">{li("每周两次，每次 23 分钟")}{li("扶桌椅，做坐站和推墙")}{li("哑铃从 1 公斤左右开始")}{li("我能练吗？哪些不做？")}</div></div>
<div class="f"></div>{band(se,96,210,VB)}<div class="f"></div><div class="px" style="flex:none">{btn("b1","好，我先去问",h=76 if se else 84)}</div>'''
def body10(se=False):
    h = body(se); a = "比如胸口痛、气短、头晕、<br>关节特别疼"; assert a in h
    return h.replace(a, "比如胸口痛、气短、头晕、<br>发烧、关节肿痛、特别累")

S = [("01_home_23min",home23,"9:41",CI,"首页","第 3 周起是 23 分钟"), ("02_doctor_question",doctor,"9:41",CI,"先问医生","第一次练之前问"), ("03_doctor_asked",asked,"9:41",CI,"问过没有","上一页点“有”才出现"), ("04_doctor_first",askfirst,"9:42",CI,"还没问","今天不开始，也不催"),
     ("05_body_check",body10,"9:43",CI,"今天的身体","每次都问，多了三种情况"), ("06_workout_up",work(1),"9:47",SKY,"跟练：站起","数两下"), ("07_workout_hold",work(2),"9:47",SKY,"跟练：停","停一下"), ("08_workout_down",work(5),"9:47",SKY,"跟练：坐下","慢慢数四下")]
def check():
    js = re.search(r"JS='''(.*?)'''", open(os.path.join(TOOLS, "v8", "check.py")).read(), re.S).group(1).replace("\\\\", "\\")
    def run(j):
        se, (n, f, t, b, *_) = j; p = page(f"chk_{n}_{int(se)}", phone(f(se), t, b, se)+js, 500, 900)[0]
        with tempfile.TemporaryDirectory() as d: h = subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--allow-file-access-from-files", f"--user-data-dir={d}", "--window-size=500,1000", "--virtual-time-budget=4000", "--dump-dom", "file://"+p], capture_output=True, text=True, timeout=60).stdout
        os.remove(p); m = re.search(r'data-r="([^"]*)"', h); return ("SE " if se else "Pro"), n, json.loads(m.group(1).replace("&quot;", '"')) if m else "NO RESULT"
    with cf.ThreadPoolExecutor(4) as ex:
        for r in ex.map(run, [(se, s) for se in (False, True) for s in S]): print(*r)
if __name__ == "__main__":
    if "check" in sys.argv: check(); sys.exit()
    J = [page(n, f'<div style="display:grid;place-items:center;height:958px">{phone(f(),t,b)}</div>', 499, 958, 3) for n, f, t, b, *_ in S]
    cell = lambda s, se: f'<div style="width:{375 if se else 411}px">{phone(s[1](se),s[2],s[3],se)}<div class="w" style="font-size:28px;margin-top:22px">{s[4]}</div><div class="soft" style="font-size:21px;margin-top:2px">{s[5]}</div></div>'
    J.append(page("00_overview", f'<div style="padding:64px 60px"><div class="song" style="font-size:60px">按书的节奏：慢慢数，慢慢做</div><div style="display:grid;grid-template-columns:repeat(4,411px);gap:52px 44px;margin-top:44px">{"".join(cell(s,False) for s in S)}</div></div>', 1896, 2190, 1.5))
    J.append(page("check_iphone_se", f'<div style="padding:40px;display:grid;grid-template-columns:repeat(4,375px);gap:36px 30px">{"".join(cell(s,True) for s in S)}</div>', 1670, 1620, 1.2))
    shot(J, 4)
