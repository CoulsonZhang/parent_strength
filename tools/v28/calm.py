"""Export the empty-handed v27 recovery pose for all eight v22 companions."""
from pathlib import Path
import sys,runpy,types
C=Path.home()/'cz-parent-strength-claude/tools'
sys.path[:0]=[str(C/'v25'),str(C/'v27')]
import marks as m
s=types.SimpleNamespace(**runpy.run_path(str(C/'v27/screens.py')))
from PIL import Image
m.TMP='/tmp/cz28design';Path(m.TMP).mkdir(exist_ok=True)
for who in 'lan guo min qiang yue song zhen bo'.split():
    pic='window_'+who+'_calm'
    tmp=Path(m.TMP)/(pic+'.png')
    m.chrome(pic,m.html(s.T.svg(393,612,s.easing(who,.745,578,393)),'html,body{margin:0;padding:0;background:transparent}'),'--default-background-color=00000000','--window-size=393,772','--force-device-scale-factor=3','--screenshot='+str(tmp))
    im=Image.open(tmp)
    im.crop((0,0,1179,1836)).save('design/ParentStrength/Resources/'+pic+'.png')
