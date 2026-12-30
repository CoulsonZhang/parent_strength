"""Compile Claude's v25 placement handoff into native layout data."""
import json, sys
from pathlib import Path
root = Path(sys.argv[1])
def read(file):
    return json.loads((root/'placements'/file).read_text())['screens']
marks, scenery, gate = map(read,['marks.json','scenery.json','gate.json'])
out={}
for name, variants in {**marks,**gate}.items():
    id=int(name[:2])
    for kind,a in variants.items():
        items=[]
        def add(b,**extra):
            items.append({**{k:b[k] for k in ('x','y','w','h','z','radius','fill','colour','name','size','weight','text','rotate','clip') if k in b},**extra})
        faces=iter('lan guo min qiang yue song zhen bo'.split())
        for b in a['boxes']:
            bd=b.get('border',{})
            if 'bottom' in bd:
                add(dict(b,y=b['y']+b['h']-bd['bottom']['width'],h=bd['bottom']['width']),fill=bd['bottom']['colour'],z=b['z']+.8)
            key=b.get('button')
            if key=='': key=next(faces,None) if id==4 else None
            if id==62 and b['w']==40: continue
            add(b,key=key,edge=bd.get('colour'),stroke=bd.get('width'),primary=b.get('style')=='b1')
        if id==73:
            for b,key in zip(items,['我叫TA','TA的名字']):b['key']=key
        if id in [71,73,74]:
            add(dict(x=10,y=56,w=112,h=58,z=99),key='返回')
        if id==60:
            row=next(i for i in items if (i.get('key') or '').startswith('怎么叫'))
            add(dict(row,y=row['y']+row['h']),key='这部手机给谁用')
        placed=a.get('scenery',[])
        z=min([p['z'] for p in placed] or [0])
        for l in (scenery.get(name) or gate[name])[kind]['layers']:
            if 'slot' in l or l.get('hidden'):continue
            if 'fill' in l: add(l,z=0,fill='#EBDFCA');continue
            p=l['picture']
            matches=[s for s in placed if s['x']-6<=l['x']+l['w']/2<=s['x']+s['w']+6 and s['y']-6<=l['y']+min(20,l['h']/2)<=s['y']+s['h']+6]
            if matches:z=max(z,matches[-1]['z'])
            c=l.get('clip')
            add(l,name=p,z=z,clip=dict(zip('xywh',c),radius=l.get('clip_corner_radius',0)) if c else None,grow=l.get('grow'))
        if id==12 or 20<=id<=29:
            k=1 if kind=='pro' else .575/.745
            add(dict(x=0,y=0 if k==1 else 426-578*k,w=393*k,h=612*k,z=z+.1,name='pose'))
        for p in a['pictures']:
            if p['name'].startswith('icon_yes') and id in [40,42,43,46,61,62]:continue
            add(p)
        for j,t in enumerate(a['texts']):
            if t.get('picture'):continue
            if id in [50,51,71] and t['text'].isdigit(): continue
            if id==75 and j==5:
                for offset in [1,2]:
                    add(dict(t,x=t['x']+offset*(a['boxes'][3]['x']-a['boxes'][2]['x'])),index=j+offset,din=True)
            if id==75 and j>5: j+=2
            add(t,index=j,din=t['font'].startswith('DIN'))
        out[str(id)+kind]=sorted(items,key=lambda i:i['z'])
Path('design/ParentStrength/Resources/Windows.json').write_text(json.dumps(out,ensure_ascii=False,indent=1))
