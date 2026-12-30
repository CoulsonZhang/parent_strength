from pathlib import Path
from PIL import Image, ImageDraw
import sys,json
root=Path('validation/round28')
sys.path.insert(0,'tools/v26')
from compare import share,srgb
results={}
def reference(name,kind):
    prefix={'30_pause':'30b','31b_stop_choice':'31b','31_pause_skipped':'31c','12_get_ready':'12b'}.get(name)
    if name.endswith('_window'):prefix=name[:2]
    if name[:3] in ('18b','21a','21b','21c','21d','37b'):prefix=name[:3]
    if prefix:return next((root/'ref').glob(prefix+'*_'+kind+'.png'),None)

for kind in ['pro','se']:
    files=sorted((root/'app').glob('*_'+kind+'.png'))
    h=370 if kind=='pro' else 306
    for start in range(0,len(files),24):
        sheet=Image.new('RGB',(1050,4*h),'#dde4eb')
        d=ImageDraw.Draw(sheet)
        for j,p in enumerate(files[start:start+24]):
            x=j%6*175;y=j//6*h
            im=srgb(p)
            ref=reference(p.stem.rsplit('_',1)[0],kind)
            if ref:
                b=srgb(ref)
                if im.size==b.size:results[p.stem]=round(share(im,b)[0],2)
            im.thumbnail((161,h-20));sheet.paste(im,(x+7,y))
            d.text((x+6,y+h-19),p.stem.rsplit("_",1)[0],fill='black')
        sheet.save(root/f'{kind}-{start//24+1}.jpg',quality=88)
print(results)
(root/'pixels.json').write_text(json.dumps(results,indent=2))

def category(name):
    code=int(name[:2])
    if code in [12,18,20,21,22,23,24,25,26,27,28,29,37]:return "训练"
    if code in [30,31,32,33]:return "暂停和停止"
    if code>=84:return "新增页面"
    return "其余流程"

labels={84:"还疼吗",85:"先问医生",86:"头晕以后",87:"保存失败",88:"视频离线",89:"打开视频",90:"记录打不开",91:"数字不对",92:"家里人",93:"接上家里人",94:"邀请过期",95:"家人离线"}
html=['''<!doctype html><html lang="zh"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>硬朗 · 第 28 轮</title>
<style>
body{margin:auto;max-width:1180px;padding:24px;background:#f5f5ef;color:#17243a;font:17px system-ui}
nav{position:sticky;top:0;background:#f5f5ef;padding:16px 0;display:flex;gap:1em;flex-wrap:wrap;border-bottom:2px solid #1d3f72}
a{color:#1d3f72}section{scroll-margin-top:100px}article{display:flex;flex-wrap:wrap;align-items:flex-start;gap:12px;border-top:1px solid #bccad0;padding-bottom:24px}
h3{width:100%;margin-bottom:0}figure{width:min(268px,44%);margin:0}img{width:100%;border:1px solid #bccad0}figcaption{padding:8px 0;font-size:14px}
</style><h1>硬朗 · 第 28 轮</h1><p>模拟器静音截屏。点图查看原图。84、85 仅供审图，正式版默认关闭。</p>
<p>标为 window 的页面用固定数据核对排版，live 使用实际视图和模拟数据。差异为任一颜色通道相差超过 16 的像素比例。动态内容不同也会计入。</p>''']
groups=["暂停和停止","训练","新增页面","其余流程"]
html.append('<nav>'+''.join(f'<a href="#g{i}">{g}</a>' for i,g in enumerate(groups))+'</nav>')
for i,g in enumerate(groups):
    html.append(f'<section id="g{i}"><h2>{g}</h2>')
    for p in sorted((root/'app').glob('*_pro.png')):
        name=p.stem[:-4]
        if category(name)!=g:continue
        label=labels.get(int(name[:2]),"")
        html.append(f'<article><h3>{name}　{label}</h3>')
        for kind,phone in [('pro','Pro'),('se','SE')]:
            app=root/'app'/f'{name}_{kind}.png'
            assert app.exists()
            pct=results.get(app.stem)
            def figure(path,title):
                url=path.relative_to(root)
                html.append(f'<figure><figcaption>{title}</figcaption><a href="{url}"><img loading="lazy" alt="{name} {phone}" src="{url}"></a></figure>')
            figure(app,phone+' · 模拟器'+(f'　差异 {pct:.2f}%' if pct is not None else ''))
            if pct is not None:
                figure(reference(name,kind),phone+' · 设计')
        html.append('</article>')
    html.append('</section>')
(root/'index.html').write_text('\n'.join(html+['</html>']))
