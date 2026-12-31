# Isolated numbers: which of 一…九 does Whisper find most likely, and what does it hear in a row?
from finalize import *
from gen import hear
import mlx.core as mx
from mlx_whisper.load_models import load_model as lw
from mlx_whisper.audio import log_mel_spectrogram,pad_or_trim
from mlx_whisper.tokenizer import get_tokenizer
w=lw(str(H/'asr'),dtype=mx.float32); tk=get_tokenizer(True,num_languages=w.num_languages,language='zh',task='transcribe'); N='一二三四五六七八九'
def best(y):
    z=resample_poly(np.pad(y,int(.4*SR)),2,3).astype('float32'); mel=pad_or_trim(log_mel_spectrogram(z,n_mels=w.dims.n_mels,padding=480000),3000,axis=-2)[None].astype(mx.float32); a=w.embed_audio(mel); s=list(tk.sot_sequence_including_notimestamps); o={}
    for i,c in enumerate(N):
        v=[]
        for t in (c+'。',c,str(i+1)):
            q=tk.encode(t); lp=mx.log(mx.softmax(w.logits(mx.array([s+q]),a)[0],axis=-1)); v.append(sum(float(lp[len(s)-1+j,x]) for j,x in enumerate(q)))
        o[c]=max(v)
    r=sorted(o,key=o.get)[::-1]; return r[0],round(o[r[0]]-o[r[1]],1),r[1]
if __name__=='__main__':
    for f in sorted((H/'takes').glob('count.3~*.wav')): print(f.stem,round(len(wavfile.read(f)[1])/SR,2),best(wavfile.read(f)[1]),flush=True)
    K=['count.1','count.2','count.3','rep.3','rep.4','rep.5','rep.6','rep.7']; Z={k:decode(OUT/f'{k}.m4a',k) for k in K}
    for k in K: b=best(Z[k]); print(k,LINES[k],b,'OK' if b[0]==LINES[k] else 'WRONG')
    gap=np.zeros(int(.5*SR),'float32'); row=lambda ks: np.concatenate([p for k in ks for p in(Z[k],gap)])
    print('in a row:',hear(row(K[:3])),'|',hear(row(K[3:])))
