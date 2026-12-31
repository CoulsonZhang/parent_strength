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
if __name__=='__main__':
    from mlx_audio.tts.utils import load_model
    m=load_model(str(P/'tts')); log=open(H/'takes.jsonl','a')
    only=sys.argv[1:] or list(LINES)
    for k in only:
        text=LINES[k]+('' if LINES[k][-1] in '。？' else '。')
        tight=ROOM.get(k,99)<=1; good=0
        for s in range(int(os.environ.get("FROM","0")),int(os.environ.get("TO","8"))):
            if shutil.disk_usage('/System/Volumes/Data').free<9*2**30: raise SystemExit('low disk')
            f=H/f'takes/{k}~{s}.wav'
            if f.exists(): continue
            mx.random.seed(5900+s); parts=list(m.generate(text=text,voice='serena',lang_code='chinese',max_tokens=400))
            y=trim(np.concatenate([np.asarray(p.audio,dtype=np.float32).reshape(-1) for p in parts]))
            r=dict(key=k,take=s,seed=5900+s,**judge(k,y,hear(y))); wavfile.write(f,SR,y)
            r['pass']=bool(r['fits'] and r['sane'] and r['pinyin_ok']); good+=r['pass']
            print(json.dumps(r,ensure_ascii=False),file=log,flush=True)
            print(k,s,'PASS' if r['pass'] else 'no',r['seconds'],r['room'],r['longest_gap'],r['heard'],flush=True)
            if good>=(3 if tight or "FROM" in os.environ else 1): break
    print('GEN_DONE',flush=True)
