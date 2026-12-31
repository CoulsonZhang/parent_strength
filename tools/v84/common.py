import json,re,sys,pathlib,numpy as np
H=pathlib.Path(__file__).resolve().parent; sys.path.append(str(H/'lib'))
P=H.parent/'pilot54'
LINES=json.loads((pathlib.Path.home()/'cz-parent-strength-Muse/round84-work/design/ParentStrength/Resources/VoiceLines.json').read_text('utf8'))
# Seconds until the next line is due. None: nothing follows on its own.
ROOM={'rest.early':10,'undo.again':6,'undo.right':6,'toeTaps.next':4,'sideSteps.next':4,'toeTaps.right':3,'toeTaps.left':3,'toeTaps.back':2,'toeTaps.switch':5,'sideSteps.right':4,'sideSteps.left':4,'sideSteps.stop':2,'sideSteps.still':1}
NEW=['place.check','body.check','rest.early','undo.again','undo.right','toeTaps.next','toeTaps.right','toeTaps.left','toeTaps.back','toeTaps.switch','sideSteps.next','sideSteps.right','sideSteps.left','sideSteps.stop','sideSteps.still','family.hello','stop.unwell']
LINES['stop.unwell']='先坐稳，歇一会儿。要是胸口痛、喘不上气，或者快要晕倒，就按红色的按钮。'
SR=24000
def trim(x,lead=.03,tail=.08):
    n=SR//100; f=np.pad(x,(0,(-len(x))%n)).reshape(-1,n); e=np.sqrt((f**2).mean(1))
    on=np.flatnonzero(e>max(e.max()*10**(-38/20),1e-3))   # 38 dB under the loudest 10 ms
    a=max(0,int(on[0]*n-lead*SR)); b=min(len(x),int((on[-1]+1)*n+tail*SR)); y=x[a:b].copy()
    k=int(.008*SR); y[:k]*=np.linspace(0,1,k); k=int(.03*SR); y[-k:]*=np.linspace(1,0,k)
    return y
