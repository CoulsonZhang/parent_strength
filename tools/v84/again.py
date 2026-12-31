# Encode every passing take of the given lines and measure the encoded file.
from finalize import *
from gen import judge,hear
C={}
for l in open(H/'takes.jsonl'):
    r=json.loads(l)
    if r['pass']: C.setdefault(r['key'],[]).append(r['take'])
final=OUT
import finalize
for k in sys.argv[1:]:
    for t in C[k]:
        finalize.OUT=H/'tmp'; _,z,r=one((k,t)); j=judge(k,z,hear(z)); print(k,t,r['seconds'],'f0',r['f0'],'LUFS',r['LUFS'],'limiter',r['limiter'],'gap',j['longest_gap'],'rate',j['rate'],'OK' if j['pinyin_ok'] else 'no',j['heard'],flush=True)
