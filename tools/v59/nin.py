# Does Serena say 您 or 你? Compare Whisper's likelihood for both spellings on clips made from each text.
from common import *
import mlx.core as mx
from mlx_audio.tts.utils import load_model
from mlx_whisper.load_models import load_model as lw
from mlx_whisper.audio import log_mel_spectrogram,pad_or_trim
from mlx_whisper.tokenizer import get_tokenizer
from scipy.io import wavfile
from scipy.signal import resample_poly
w=lw(str(H/'asr'),dtype=mx.float32); tk=get_tokenizer(True,num_languages=w.num_languages,language='zh',task='transcribe')
def score(y,text):
    z=resample_poly(np.pad(y,int(.4*SR)),2,3).astype('float32')
    mel=log_mel_spectrogram(z,n_mels=w.dims.n_mels,padding=480000); mel=pad_or_trim(mel,3000,axis=-2)[None].astype(mx.float32)
    t=tk.encode(text); s=list(tk.sot_sequence_including_notimestamps); lp=mx.log(mx.softmax(w.logits(mx.array([s+t]),w.embed_audio(mel))[0],axis=-1))
    return sum(float(lp[len(s)-1+i,c]) for i,c in enumerate(t))
A,B='您好,我陪您练,咱们慢慢来。','你好,我陪你练,咱们慢慢来。'
def margin(y): return round(score(y,A)-score(y,B),1)
r={}
for i in range(8):
    f=H/f'takes/hello~{i}.wav'
    if f.exists(): r[i]=margin(wavfile.read(f)[1])
print('您 text: 您-minus-你',r,flush=True)
m=load_model(str(P/'tts')); q=[]
for s in range(8):
    mx.random.seed(5900+s); q.append(margin(trim(np.concatenate([np.asarray(p.audio,dtype=np.float32).reshape(-1) for p in m.generate(text='你好，我陪你练。咱们慢慢来。',voice='serena',lang_code='chinese',max_tokens=400)]))))
print('你 text: 您-minus-你',q)
