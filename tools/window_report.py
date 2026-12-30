"""Generate an offline visual review from compare_windows.swift output."""
import csv, sys
from pathlib import Path
from statistics import mean
number = sys.argv[1] if len(sys.argv)>1 else "25"
root = Path("validation/round"+number)
with (root/"pixels.csv").open() as stream:
    rows = list(csv.reader(stream))[1:]
assert len(rows) == 49
html = """<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>窗前 · Round 25 comparison</title>
<style>
body{margin:24px auto;padding:0 14px;max-width:1040px;font:16px/1.5 system-ui;background:#f5f5ef;color:#17243a}
h1{font-size:30px} h2{margin:8px 0;font-size:22px}a{color:#1d3f72}nav{display:flex;flex-wrap:wrap;gap:8px}
nav a{background:white;padding:6px 12px;border-radius:8px}
article{padding:24px 0;border-bottom:1px solid #bbb}section{display:grid;grid-template-columns:repeat(3,1fr);gap:10px}
figure{margin:0} div{position:relative;aspect-ratio:393/852;overflow:hidden;isolation:isolate}
img{width:100%;height:100%;position:absolute;inset:0}img.ref{width:126.972%;height:112.441%;left:-13.486%;top:-6.221%}
.diff img:last-child{mix-blend-mode:difference}small{color:#465878}figcaption{font-weight:600}
</style><h1>窗前 · Round 25</h1>
<p>Muted iPhone 17 simulator captures alongside the design export. Click an image for the original file.
The third column shows the browser’s absolute color difference. Black means equal colors.
The pictures include the system bars. Measurements exclude the top 58 and bottom 34 reference points.</p>
<p>Metrics compare sRGB at 786 × 1704 after removing the 106 px mockup surround.
Δ &gt; 16 counts a pixel if any RGB channel differs by more than 16 of 255.
Exact counts any difference. MAE is mean absolute error per channel.
The first 45 screens use v22. Screens 80–83 use v25.</p>"""
html = html.replace("Round 25","Round "+number)
if number == "26":
    html += """<p>Round 26 uses a frozen demo date, selected sample answers, training poses and mountain heights.
    Live workouts follow the timer. QR data differs. “Close” means ≤3% above 16, “Review” means &gt;3%.
    These are review bands chosen for this report. Only zero changed pixels counts as exact.</p>"""
    baseline = {r[0]:r[2] for r in list(csv.reader(Path("validation/round25/pixels.csv").open()))[1:]}
    summary = ["|Screen and capture|Round 25 >16|Round 26 >16|Exact differences|MAE|Status|","|---|---:|---:|---:|---:|---|"]
for label, group in [("v22",rows[:45]),("v25",rows[45:])]:
    values = [mean(float(row[j]) for row in group) for j in (1,2,3)]
    html += f'<p><strong>{label} · {len(group)} screens</strong> &nbsp; Δ &gt; 16 on {values[1]:.2f}% · exact differences on {values[0]:.2f}% · MAE {values[2]:.2f}</p>'
    print(label,values)
html += '<nav id="top">'+''.join(f'<a href="#s{x[:2]}">{x[:2]}</a>' for x,*_ in rows)+'</nav>'
for x,exact,delta,mae in rows:
    status = ""
    if number == "26":
        status = "Close" if float(delta)<=3 else "Review"
        summary.append(f"|[{x}](sim/{x}.png)|{baseline[x]}%|{delta}%|{exact}%|{mae}|{status}|")
        status += f" · Round 25 {baseline[x]}% → "
    ref=f'<img class="ref" loading="lazy" src="v22/{x}.png" alt="Mockup">'
    sim=f'<img loading="lazy" src="sim/{x}.png" alt="Simulator">'
    html+=f"""<article id="s{x[:2]}"><a href="#top" style="float:right">Index ↑</a>
    <h2>{x.replace('_',' ')}</h2><p>{status}Δ &gt; 16 on {delta}% · exact differences on {exact}% · MAE {mae}</p>
    <section><figure><figcaption>Mockup</figcaption><a href="v22/{x}.png"><div>{ref}</div></a></figure>
    <figure><figcaption>Simulator</figcaption><a href="sim/{x}.png"><div>{sim}</div></a></figure>
    <figure><figcaption>Difference</figcaption><div class="diff">{ref}{sim}</div></figure></section></article>"""
(root/"index.html").write_text(html+"</html>")

if number == "26":
    (root/"screens.md").write_text("# Round 26 pixel review\n\n[Comparison gallery](index.html) · [Method and limitations](../../PROCESS.md#round-26--2026-12-30)\n\nClose means at most 3% of pixels exceed a 16-level RGB channel difference. Review means above 3%. No screen is pixel-identical.\n\n"+"\n".join(summary)+"\n")
