"""Measure Claude's v27 local SVG layouts with the v25 exporter, then compile native WindowPage controls."""
import sys,os,json,inspect,concurrent.futures
from pathlib import Path
C=Path.home()/'cz-parent-strength-claude/tools'
sys.path[:0]=[str(C/'v25'),str(C/'v27')]
import marks as m
sys.path.insert(0,str(C/"v27"))
import runpy,types; s=types.SimpleNamespace(**runpy.run_path(str(C/"v27"/"screens.py")))
m.TMP='/tmp/cz28design';os.makedirs(m.TMP,exist_ok=True)
m.JOBS=[(se,n,f,t) for se in (False,True) for n,f,t,*_ in s.V.ALL if not n.startswith('30a') and (n[:2] in ("30","31") or int(n[:2])>=84) and not(se and n[:2] in s.V.FAM)]
R=Path('design/ParentStrength/Resources')
J=Path(m.TMP)/'raw.json'
if not J.exists():m.measure()
exec(inspect.getsource(m.place).split('    b = lambda')[0]+'    return out\n',m.__dict__)
pages=m.place()
def draw(job):
 se,n,f,t=job
 kind='se' if se else 'pro'; k=2 if se else 3; W,H=(375,667) if se else (393,852)
 L=pages[n][kind]; name=n+'_'+kind
 body=m.ph(*job)
 def render(tag,target,css):
  m.chrome(name+tag,m.html(body,'html,body{margin:0;padding:0;background:transparent}.phone{padding:0!important;border-radius:0!important;background:transparent!important}.scr{border-radius:0!important}.sb,.sb *,.isl,.bar{visibility:hidden!important}'+css),'--default-background-color=00000000',f'--window-size={W},{H+160}',f'--force-device-scale-factor={k}','--screenshot='+str(target.resolve()))
 render('ref',Path('validation/round28/ref')/(name+'.png'),'')
 from PIL import Image
 ref=Path('validation/round28/ref')/(name+'.png')
 with Image.open(ref) as image:image.crop((0,0,W*k,H*k)).save(ref)
 if n.startswith('91') or '--refs-only' in sys.argv:return
 # Only the illustration, with the character and all interface elements removed.
 for i,a in enumerate(L['scenery']):
  pic='scene_'+name+'_'+str(i)
  css='.scr,.scr *{visibility:hidden!important}.scr svg:not(svg svg),.scr svg:not(svg svg) *{visibility:visible!important}.scr svg[data-ic],.scr svg[data-ic] *,.scr .sb svg,.scr .sb svg *,.scr svg[data-seal],.scr svg[data-seal] *,.scr .hp,.scr .hp *{visibility:hidden!important}'
  from PIL import Image
  tmp=Path(m.TMP)/(pic+'.png')
  render(str(i),tmp,css)
  im=Image.open(tmp)
  x,y,w,h=[round(a[q]*k) for q in 'xywh']
  im.crop((x,y,x+w,y+h)).save(R/(pic+'.png'))
  L['pictures'].insert(0,dict(name=pic,**{q:a[q] for q in 'xywhz'}))
with concurrent.futures.ThreadPoolExecutor(3) as ex:list(ex.map(draw,m.JOBS))
if '--refs-only' not in sys.argv:json.dump(pages,open('tools/v28/pages.json','w'),ensure_ascii=False,indent=1)
