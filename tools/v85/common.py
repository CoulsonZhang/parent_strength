import json,re,sys,pathlib,numpy as np
H=pathlib.Path(__file__).resolve().parent; sys.path.append(str(H/'lib'))
P=H.parent/'pilot54'
LINES=json.loads((pathlib.Path.home()/'cz-parent-strength-gpt/parent_strength/design/ParentStrength/Resources/VoiceLines.json').read_text('utf8'))
# Seconds until the next line is due. None: nothing follows on its own.
ROOM={'warm.march':5,'tandem.next':4,'push.next':3,'push.out':2,'hinge.next':4,'sideSteps.still':1}
NEW=['warm.march','tandem.next','push.next','push.out','hinge.next','place.check','sideSteps.still']
SR=24000
def trim(x,lead=.03,tail=.08):
    n=SR//100; f=np.pad(x,(0,(-len(x))%n)).reshape(-1,n); e=np.sqrt((f**2).mean(1))
    on=np.flatnonzero(e>max(e.max()*10**(-38/20),1e-3))   # 38 dB under the loudest 10 ms
    a=max(0,int(on[0]*n-lead*SR)); b=min(len(x),int((on[-1]+1)*n+tail*SR)); y=x[a:b].copy()
    k=int(.008*SR); y[:k]*=np.linspace(0,1,k); k=int(.03*SR); y[-k:]*=np.linspace(1,0,k)
    return y
