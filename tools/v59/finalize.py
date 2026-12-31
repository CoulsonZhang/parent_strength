# choose takes, normalise loudness, encode, then measure the encoded files again. Never plays anything.
from common import *
import subprocess, hashlib, warnings, pyloudnorm as pyln
from concurrent.futures import ThreadPoolExecutor
from scipy.io import wavfile
from scipy.signal import resample_poly
from scipy.ndimage import minimum_filter1d, uniform_filter1d
warnings.filterwarnings('ignore')
TARGET,CEIL=-18.0,-2.0
OUT=pathlib.Path.home()/'cz-parent-strength-gpt/parent_strength/design/ParentStrength/Resources/Voice'; OUT.mkdir(exist_ok=True); (H/'tmp').mkdir(exist_ok=True)
def lufs(x):   # short words are repeated so that the 400 ms blocks see enough signal
    if len(x)<3*SR: x=np.tile(x,int(np.ceil(3*SR/len(x))))
    return pyln.Meter(SR).integrated_loudness(x)
def tp(x): return 20*np.log10(abs(resample_poly(x,4,1)).max())
def limit(x,ceil):
    c=10**(ceil/20); u=resample_poly(x,4,1); pk=abs(u)[:len(x)*4].reshape(-1,4).max(1)
    g=np.minimum(1,c/np.maximum(pk,1e-9)); w=int(.005*SR)|1
    g=uniform_filter1d(minimum_filter1d(g,2*w+1),w); return x*g,20*np.log10(g.min())
def master(x):
    gain=TARGET-lufs(x); 
    for _ in range(6):
        y,red=limit(x*10**(gain/20),CEIL-.3); err=TARGET-lufs(y)
        if abs(err)<.05: break
        gain+=err
    return y.astype('float32'),gain,red
def f0(x):   # YIN: first dip of the normalised difference, so octave slips are rare
    v=[]; n=int(.03*SR); L=SR//110; H0=SR//500; mx=max(abs(x))
    for i in range(0,len(x)-n-L,int(.01*SR)):
        s=x[i:i+n]
        if np.sqrt((s*s).mean())<mx*.08: continue
        d=np.array([((s-x[i+t:i+t+n])**2).sum() for t in range(1,L)]); c=d*np.arange(1,L)/np.maximum(np.cumsum(d),1e-12)
        b=np.flatnonzero(c[H0:]<.15)
        if len(b):
            t=H0+b[0]
            while t+1<len(c) and c[t+1]<c[t]: t+=1
            v.append(SR/(t+1))
    return float(np.median(v)) if v else None
def decode(p,name):
    w=H/f'tmp/{name}.wav'; subprocess.run(['afconvert','-f','WAVE','-d','LEI16@24000',str(p),str(w)],check=True); s,x=wavfile.read(w); w.unlink(); assert s==SR and x.ndim==1; return x.astype('float32')/32768
def one(kv):
    k,t=kv; s,x=wavfile.read(H/f'takes/{k}~{t}.wav'); y,gain,red=master(x)
    w=H/f'tmp/{k}.in.wav'; wavfile.write(w,SR,(np.clip(y,-1,1)*32767).astype('int16')); o=OUT/f'{k}.m4a'
    subprocess.run(['afconvert','-f','m4af','-d','aac','-b','64000','-q','127','-s','0',str(w),str(o)],check=True); w.unlink()
    z=decode(o,k); return k,z,dict(key=k,take=t,seed=5900+t,seconds=round(len(z)/SR,3),room=ROOM.get(k),raw_LUFS=round(lufs(x),1),LUFS=round(lufs(z),2),true_peak=round(tp(z),2),gain=round(gain,1),limiter=round(red,1),f0=round(f0(z) or 0),bytes=o.stat().st_size,sha256=hashlib.sha256(o.read_bytes()).hexdigest())
if __name__=='__main__':
    pick=json.loads((H/'pick.json').read_text()); assert set(pick)==set(LINES)
    with ThreadPoolExecutor(6) as ex: res=list(ex.map(one,pick.items()))
    from gen import judge,hear
    with open(H/'final.jsonl','w') as f:
        for k,z,r in res:
            j=judge(k,z,hear(z)); r.update({a:j[a] for a in('heard','text_ok','pinyin_ok','longest_gap','rate','fits')}); print(json.dumps(r,ensure_ascii=False,default=float),file=f)
    print('files',len(list(OUT.glob('*.m4a'))),'pinyin ok',sum(j[2]['pinyin_ok'] for j in res)) 
    R=[r for _,_,r in res]; print('LUFS',min(r['LUFS'] for r in R),max(r['LUFS'] for r in R),'TP max',max(r['true_peak'] for r in R),'limiter',min(r['limiter'] for r in R),'total s',sum(r['seconds'] for r in R),'bytes',sum(r['bytes'] for r in R)); f=[r['f0'] for r in R]; print('f0 median',np.median(f)); print('f0 outliers',[(r['key'],r['f0']) for r in R if abs(np.log2(max(r['f0'],1)/np.median(f)))>.35])
