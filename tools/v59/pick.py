# Choose one take per line from those that passed: pitch near the whole set, pace near 4 characters a second, exact transcript.
import collections, json, math
from concurrent.futures import ProcessPoolExecutor
from scipy.io import wavfile
from finalize import f0, H
BAD = {('reach', 0)} | {('count.3', t) for t in (0, 1, 2, 9, 10, 11, 12)}   # failed or weak after encoding
def pitch(a): return f0(wavfile.read(H/f'takes/{a[0]}~{a[1]}.wav')[1]) or 0
if __name__ == '__main__':
    d = collections.defaultdict(list)
    for l in open(H/'takes.jsonl'):
        r = json.loads(l)
        if r['pass'] and (r['key'], r['take']) not in BAD: d[r['key']].append(r)
    A = [(k, r['take']) for k, v in d.items() for r in v]
    with ProcessPoolExecutor(6) as ex: F = dict(zip(A, ex.map(pitch, A)))
    M = sorted(F.values())[len(F)//2]
    off = lambda r: math.log2(max(F[(r['key'], r['take'])], 1)/M)*12
    cost = lambda r: max(0, abs(off(r))-3) + abs(math.log2(r['rate']/4))*3 + (not r['text_ok'])
    P = {k: min(v, key=cost) for k, v in d.items()}
    json.dump({k: r['take'] for k, r in P.items()}, open(H/'pick.json', 'w'))
    print(len(P), 'median pitch', round(M))
    print('pitch off by semitones', [(k, round(off(r), 1), len(d[k])) for k, r in P.items() if abs(off(r)) > 4])
    print('tight', [(k, r['seconds'], r['room']) for k, r in P.items() if r['room'] and r['room']-r['seconds'] < .3])
    print('pace', [(k, r['rate']) for k, r in P.items() if len(r['heard']) > 3 and not 2.4 < r['rate'] < 5.4])
