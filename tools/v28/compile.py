"""Apply the v27 customizations after measuring all new controls."""
from copy import deepcopy


def customize(data):
    for key,page in data.items():
        items=page['items']
        if key.startswith('91'):
            for i in items:
                if 'text' in i and i['index']>=2:i['index']+=6
            for item in items:
                if 'edge' in item and item['w']<60:
                    item.update(role='digit',index=2+sum(1 for v in items if 'edge' in v and v['w']<60 and v['x']<item['x']))
    for kind in ('se','pro'):
        a=data['91'+kind]['items']
        a.insert(1,data["75"+kind]["items"][0 if kind=="se" else 1])
    for kind in ('se','pro'):
        page=deepcopy(data['87'+kind])
        dy=70 if kind=='se' else 82
        def shift(i,delta):
            i['y']+=delta
            for line in i.get('lines',[]):line[3]+=delta
        for item in page['items']:
            if item.get('key')=='再点一次':shift(item,-dy)
        for original in data['30'+kind]['items']:
            if original.get('key')!='不练了':continue
            item=deepcopy(original)
            shift(item,dy)
            item['key']='先回首页'
            if item.get('text'):
                item['index']=3
                item['text']='先回首页'
                line=item['lines'][0]
                line[0]=item['text']
                line[1]-=item['size']/2
                line[2]+=item['size']
            page['items'].append(item)
        data['97'+kind]=page
    # Family mocks have no compact artboard. Keep their type sizes and move the footer on screen.
    for number in (94,95):
        compact=deepcopy(data[str(number)+'pro'])
        for item in compact['items']:
            offset=-163 if item['y']>700 else -36
            shift(item,offset)
            if item.get('key')=='返回':continue
            if item['w']>=340:
                item['w']-=18
                if number==95 and item.get('name'):item['h']-=7
            elif item['x']>30:
                delta=-18 if item['x']>200 else -9
                item['x']+=delta
                for line in item.get('lines',[]):line[1]+=delta
                if 'box' in item:item['box'][0]+=delta
        data[str(number)+'se']=compact
    # Rounds 30 and 31, from the two design reviews.
    import runpy
    from pathlib import Path
    runpy.run_path(str(Path(__file__).resolve().parent.parent/'v31'/'layouts.py'))['customize'](data)
    runpy.run_path(str(Path(__file__).resolve().parent.parent/'v34'/'layouts.py'))['customize'](data)
    runpy.run_path(str(Path(__file__).resolve().parent.parent/'v38'/'layouts.py'))['customize'](data)
    runpy.run_path(str(Path(__file__).resolve().parent.parent/'v40'/'layouts.py'))['customize'](data)
    runpy.run_path(str(Path(__file__).resolve().parent.parent/'v41'/'layouts.py'))['customize'](data)
    runpy.run_path(str(Path(__file__).resolve().parent.parent/'v84'/'layouts.py'))['customize'](data)
