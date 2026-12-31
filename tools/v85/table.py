import json,csv,os,collections
H=os.path.expanduser('~/cz-voice-test/round85/'); R=os.path.expanduser('~/cz-parent-strength-gpt/parent_strength/')
L=json.load(open(R+'design/ParentStrength/Resources/VoiceLines.json')); T=collections.Counter(); P=collections.Counter()
for l in open(H+'takes.jsonl'):
    r=json.loads(l)
    if r['take']<90000: T[r['key']]+=1; P[r['key']]+=r['pass']
old={}
for f in('round59','round84'):
    for r in csv.DictReader(open(R+f'validation/{f}/voice.csv')): old[r['key']]=r
with open(R+'validation/round85/voice.csv','w') as f:
    w=csv.writer(f,lineterminator='\n'); w.writerow('key,text,seconds,slot_seconds,whisper_heard,same_characters,same_sounds,LUFS,true_peak_dBTP,limiter_dB,pitch_Hz,old_pitch_Hz,old_seconds,seed,pauses_shortened_s,takes,takes_rejected,sha256'.split(','))
    for l in open(H+'final.jsonl'):
        r=json.loads(l); k=r['key']; o=old[k]; e=r['take']>90000
        w.writerow([k,L[k],r['seconds'],r['room'] or '',r['heard'],r['text_ok'],r['pinyin_ok'],r['LUFS'],round(r['true_peak'],2),r['limiter'],r['f0'],o['pitch_Hz'],o['seconds'],r['seed']-(90000 if e else 0),0.39 if e else 0,T[k],T[k]-P[k],r['sha256']])
        print(k,o['pitch_Hz'],'->',r['f0'],o['seconds'],'->',r['seconds'],r['LUFS'],round(r['true_peak'],2),'lim',r['limiter'],r['pinyin_ok'],r['heard'][:18])
