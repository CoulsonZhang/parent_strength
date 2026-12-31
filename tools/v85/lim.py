from finalize import *
import finalize
def frac(x):
    gain=TARGET-lufs(x)
    for _ in range(6):
        u=x*10**(gain/20); y,red=limit(u,CEIL-.3); err=TARGET-lufs(y)
        if abs(err)<.05: break
        gain+=err
    g=20*np.log10(np.maximum(abs(y),1e-9)/np.maximum(abs(u),1e-9)); m=abs(u)>1e-3; g=np.where(m,g,0)
    return red,*(round(1000*float((g<-t).sum())/SR,1) for t in(1,3,5)),round(len(x)/SR,2)
if __name__=="__main__":
  for k,t in [('push.next',6025),('place.check',6008),('place.check',6009),('place.check',6012),('place.check',6005),('hinge.next',6071),('tandem.next',6015)]:
    print(k,t,'max dB, ms>1, ms>3, ms>5, s:',frac(wavfile.read(H/f'takes/{k}~{t}.wav')[1]),flush=True)
