from common import *
import os, mlx.core as mx, time, shutil, mlx_whisper
from scipy.io import wavfile
from scipy.signal import resample_poly
from pypinyin import lazy_pinyin, Style
DIG=dict(zip('0123456789','零一二三四五六七八九'))
def clean(s): return re.sub(r'[\W_]+','',s.replace('120','幺二零').translate(str.maketrans(DIG)))
def py(s): return lazy_pinyin(clean(s),style=Style.TONE3,neutral_tone_with_five=True)
def bare(s): return [re.sub(r'\d','',p) for p in py(s)]
def hear(y):
    z=resample_poly(np.pad(y,int(.4*SR)),2,3).astype('float32')
    return mlx_whisper.transcribe(z,path_or_hf_repo=str(H/'asr'),language='zh',temperature=0,condition_on_previous_text=False,verbose=None)['text'].strip()
def judge(k,y,heard):
    t=LINES[k]; n=len(clean(t)); d=len(y)/SR; e=np.sqrt((y[:len(y)//240*240].reshape(-1,240)**2).mean(1)); on=np.flatnonzero(e>e.max()*10**(-38/20))
    gap=(int(np.diff(on).max())-1)/100 if len(on)>1 else 0
    r=dict(seconds=round(d,2),room=ROOM.get(k),rate=round(n/d,2),longest_gap=gap,heard=heard,text_ok=clean(t)==clean(heard),pinyin_ok=py(t)==py(heard),bare_ok=bare(t)==bare(heard))
    r['fits']=k not in ROOM or d<=ROOM[k]-.12
    r['sane']=1.5<=r['rate']<=6.5 and gap<=.9
    return r
# Two processes, so that both models are never in memory together. gen.py say FROM TO [keys] writes takes. gen.py check judges the new ones.
def low():
    if shutil.disk_usage('/System/Volumes/Data').free<8.15*2**30: raise SystemExit('low disk')
if __name__=='__main__':
    if sys.argv[1]=='say':
        from mlx_audio.tts.utils import load_model
        mx.set_cache_limit(256*2**20); low(); m=load_model(str(P/'tts'))
        for k in sys.argv[4:] or NEW:
            text=LINES[k]+('' if LINES[k][-1] in '。？' else '。')
            for s in range(int(sys.argv[2]),int(sys.argv[3])):
                f=H/f'takes/{k}~{s}.wav'
                if f.exists(): continue
                low(); mx.random.seed(5900+s)
                y=trim(np.concatenate([np.asarray(p.audio,dtype=np.float32).reshape(-1) for p in m.generate(text=text,voice='serena',lang_code='chinese',max_tokens=400)]))
                wavfile.write(f,SR,y); print(k,s,round(len(y)/SR,2),flush=True)
    else:
        seen={(r['key'],r['take']) for r in map(json.loads,open(H/'takes.jsonl'))} if (H/'takes.jsonl').exists() else set()
        with open(H/'takes.jsonl','a') as log:
            for f in sorted((H/'takes').glob('*.wav')):
                k,s=f.stem.split('~'); s=int(s)
                if (k,s) in seen: continue
                low(); y=wavfile.read(f)[1]; r=dict(key=k,take=s,seed=5900+s,**judge(k,y,hear(y))); r['pass']=bool(r['fits'] and r['sane'] and r['pinyin_ok'])
                print(json.dumps(r,ensure_ascii=False),file=log,flush=True); print(k,s,'PASS' if r['pass'] else 'no',r['seconds'],r['room'],r['longest_gap'],r['heard'],flush=True)
    print('DONE',flush=True)
