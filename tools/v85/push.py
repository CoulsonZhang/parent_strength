from finalize import *
import finalize,shutil
from gen import judge,hear
from lim import frac
def runs(x):
    n=SR//100; e=np.sqrt((x[:len(x)//n*n].reshape(-1,n)**2).mean(1)); q=e<e.max()*10**(-38/20); r=[];a=None
    for i,v in enumerate(list(q)+[False]):
        if v and a is None: a=i
        if not v and a is not None: r.append((i-a,a)); a=None
    return sorted(r,reverse=True)
for l in open('takes.jsonl'):
    r=json.loads(l)
    if r['key']!='push.next' or not r['pinyin_ok'] or not 2.5<r['seconds']<=3.3: continue
    x=wavfile.read(H/f"takes/push.next~{r['take']}.wav")[1]; need=r['seconds']-2.84; R=[q for q in runs(x) if q[0]>=15][:3]
    f=f0(x); fr=frac(x); room=sum(max(0,q[0]/100-.16) for q in R); print(r['take'],r['seconds'],'f0',round(f),'lim',round(float(fr[0]),1),fr[1:4],'pauses',R,'need',round(need,2),'can',round(room,2),flush=True)
    if room>=need and f<315 and fr[0]>-5:
        parts=[];cut=need;last=0
        for n,a in sorted(R,key=lambda q:q[1]):
            c=min(cut,max(0,n/100-.16)); s=int((a+n/2)*SR/100-c*SR/2); parts.append(x[last:s]); last=s+int(c*SR); cut-=c
        parts.append(x[last:]); y=np.concatenate(parts).astype('float32'); t=90000+r['take']; wavfile.write(H/f'takes/push.next~{t}.wav',SR,y)
        finalize.OUT=H/'tmp'; _,z,m=one(('push.next',t)); j=judge('push.next',z,hear(z)); print('  EDIT',t,m['seconds'],m['f0'],m['LUFS'],m['true_peak'],'lim',m['limiter'],j['longest_gap'],j['pinyin_ok'],j['heard'],flush=True)
