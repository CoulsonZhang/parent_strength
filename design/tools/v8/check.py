"""Layout check in real Chrome: clipped flex areas, text outside the screen, overlapping text. python3 check.py"""
import subprocess, tempfile, re, json
from ui import *; from shot import CHROME
JS='''<script>document.fonts.ready.then(()=>{const out=[];const S=document.querySelector('.scr').getBoundingClientRect();
document.querySelectorAll('.scr .f,.scr .c').forEach(e=>{if(e.scrollHeight>e.clientHeight+2&&!e.querySelector(':scope > svg'))out.push('CLIP '+(e.scrollHeight-e.clientHeight)+' '+e.innerText.slice(0,14).replace(/\\n/g,'/'))});
const L=[];const w=document.createTreeWalker(document.querySelector('.scr'),4);while(w.nextNode()){const n=w.currentNode;if(!n.data.trim()||n.parentElement.closest('svg'))continue;const r=document.createRange();r.selectNodeContents(n);const fs=parseFloat(getComputedStyle(n.parentElement).fontSize);const Q=[...r.getClientRects()];if(Q.length>1&&Q[Q.length-1].width<fs*2.2)out.push('ORPHAN '+n.data.trim().slice(-8));for(const q of Q){const m=(q.top+q.bottom)/2,h=fs*.46;if(n.parentElement.closest('.sb'))continue;L.push([n.data.trim().slice(0,10),q.left,m-h,q.right,m+h,fs])}}
L.forEach((a,i)=>{if(a[1]<S.left+6||a[3]>S.right-6||a[4]>S.bottom-4)out.push('OUT '+a[0]);L.slice(i+1).forEach(b=>{if(a[1]<b[3]-1&&b[1]<a[3]-1&&a[2]<b[4]-1&&b[2]<a[4]-1)out.push('OVER '+a[0]+' x '+b[0])})});
const B=[...document.querySelectorAll('.scr .b,.scr .plate')].map(e=>[e.innerText.slice(0,8).replace(/\\n/g,'/'),e.getBoundingClientRect()]);
L.forEach(a=>B.forEach(([t,r])=>{const inside=a[1]>=r.left-1&&a[3]<=r.right+1&&a[2]>=r.top-1&&a[4]<=r.bottom+1;const hit=a[1]<r.right&&r.left<a[3]&&a[2]<r.bottom&&r.top<a[4];if(hit&&!inside)out.push('CROSS '+a[0]+' x '+t)}));
const btn=[...document.querySelectorAll('.scr .b')].map(e=>Math.round(e.getBoundingClientRect().height));
document.body.setAttribute('data-r',JSON.stringify({out,min:Math.min(...L.map(a=>a[5])),btn:Math.min(...btn,999)}));document.querySelectorAll('.phone').forEach(e=>e.remove())})</script>'''
FAM = {"01_add_elder", "02_invite_qr", "20_family_overview", "21_elder_detail"}
import sys, concurrent.futures as cf
def run(j):
    se, n, f, t, b = j; html = f(se)
    if "--selftest" in sys.argv: html = html.replace("font-size:36px", "font-size:36px;margin-bottom:-60px").replace("font-size:28px", "font-size:58px")
    p = page(f"chk_{n}_{int(se)}", phone(html, t, b, se)+JS, 500, 900)[0]
    with tempfile.TemporaryDirectory() as d: h = subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--allow-file-access-from-files", f"--user-data-dir={d}", "--window-size=500,1000", "--virtual-time-budget=4000", "--dump-dom", "file://"+p], capture_output=True, text=True, timeout=60).stdout
    os.remove(p); m = re.search(r'data-r="([^"]*)"', h); return se, n, json.loads(m.group(1).replace("&quot;", '"')) if m else {"out": ["NO RESULT"]}
J = [(se, n, f, t, b) for se in (False, True) for n, f, t, b, *_ in SCREENS if not (se and n in FAM)]
if "--selftest" in sys.argv: J = [j for j in J if j[1][:2] in ("07", "11", "14")]
with cf.ThreadPoolExecutor(4) as ex: R = list(ex.map(run, J))
for se, n, r in R: print("SE " if se else "Pro", n, "font", r.get("min"), "button", r.get("btn"), r["out"] or "ok")
print("screens", len(R), "problems", sum(len(r["out"]) for *_, r in R))
