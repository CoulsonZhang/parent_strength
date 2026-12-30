"""Render the approved training artboards at simulator scale, without phone chrome."""
from pathlib import Path
import sys,runpy,types,concurrent.futures
C=Path.home()/'cz-parent-strength-claude/tools'
sys.path[:0]=[str(C/'v25'),str(C/'v27')]
import marks as m
s=types.SimpleNamespace(**runpy.run_path(str(C/'v27/screens.py')))
m.TMP='/tmp/cz28design';Path(m.TMP).mkdir(exist_ok=True)
def render(job):
    se,n,f,t=job
    W,H,k,kind=(375,667,2,'se') if se else (393,852,3,'pro')
    target=Path('validation/round28/ref')/(n+'_'+kind+'.png')
    css='html,body{margin:0;padding:0;background:transparent}.phone{padding:0!important;border-radius:0!important;background:transparent!important}.scr{border-radius:0!important}.sb,.sb *,.isl,.bar{visibility:hidden!important}'
    m.chrome(target.stem,m.html(m.ph(*job),css),'--default-background-color=00000000',f'--window-size={W},{H+160}',f'--force-device-scale-factor={k}','--screenshot='+str(target.resolve()))
    from PIL import Image
    with Image.open(target) as image:image.crop((0,0,W*k,H*k)).save(target)
jobs=[(se,n,f,t) for se in (False,True) for n,f,t,*_ in s.V.ALL if n[:2] in ('12','18','21','37')]
with concurrent.futures.ThreadPoolExecutor(2) as pool:list(pool.map(render,jobs))
