"""Static review checks only. This file cannot create a SessionProgram."""
import json
import re
from pathlib import Path

root = Path(__file__).resolve().parents[1]
data = json.loads((root / 'library-v3.diff.json').read_text())
old = json.loads((root / 'library-v2.diff.json').read_text())
entries = data['changes']
by_id = {e['id']: e for e in entries}
plans = data['plans']
if not __debug__:
    raise RuntimeError('Run without -O')
assert len(by_id) == len(entries) == 38
assert [e['number'] for e in entries] == list(range(1, 39))
assert list(by_id)[:24] == [e['id'] for e in old['changes'][:24]]
assert set(e['id'] for e in old['changes'] + old['add']) - by_id.keys() == {'unloadedWalk'}
assert [by_id[k]['number'] for k in ('supportedKneeCurl','neckBackStretch','fingerMarch')] == [25,29,32]
for obj in [data, *entries, *plans.values()]:
    assert obj['enabled'] is False and obj['schedulable'] is False and obj['review'] == 'required'
for e in entries:
    assert e['approvals'] == []
    for s in e['sources']:
        assert 1 <= s['page'] <= {'GS': 73, 'Guide': 119}[s['book']]
implementation = data['implementation']
catalog = (root / implementation['catalog']).read_text()
assert implementation['ownerApproval']['reviewer'] == 'CZ'
assert implementation['professionalApproval'] is None
assert re.findall(r'Entry\(number: (\d+), id: "([^"]+)", name: "([^"]+)"', catalog) == [
    (str(e['number']), e['id'], e['name']) for e in entries]
assert [e['number'] for e in entries if e['decision'] == 'change'] == [1,3,5,10,13,18,19,21,27,30]
assert by_id['suitcase']['decision'] == 'reserve' and by_id['wallReach']['decision'] == 'retire'
for path in [root/'ParentStrength', root/'design/ParentStrength']:
    assert not list(path.rglob('library-v3*'))
    assert all('library-v3' not in f.read_text() for f in path.rglob('*.swift'))

def candidate(key):
    e = by_id[key]
    assert e['decision'] not in ('hold','retire','reserve','park')
    return e

def seconds(key, plan):
    e = candidate(key)
    if 'windowsSeconds' in e:
        return sum(e['windowsSeconds'])
    t = sum(e['beatsSeconds']) * plan['reps']
    return 2*t + plan['rowSwitchSeconds'] if key == 'row' else t

for key, expected in [('starter18',1080),('a23',1380),('b23',1380)]:
    p = plans[key]
    assert p['warmup30'] == ['marchInPlace','fingerMarch','weightShift','supportedHinge','easySitStand']
    assert candidate('weightShift')['seconds'] == 30
    candidate('fingerMarch')
    total = p['prepSeconds'] + 30*len(p['warmup30']) + p['setupSeconds'] + p['roundRestSeconds']
    assert len(p['rounds']) == 2
    for moves in p['rounds']:
        assert len(moves) == 6 and moves[0] == 'tandem'
        total += sum(seconds(m,p) for m in moves) + (len(moves)-1)*p['transitionSeconds']
    for move in p['cooldown30']:
        assert seconds(move.split('.')[0],p) == 30
        total += 30
    assert total == expected == p['totalSeconds']
    for option in p['manualRound2BalanceOptions']:
        assert seconds(option,p) == seconds('tandem',p) == 45
        assert 'watchingCompanionWithinReach' in candidate(option)['requires']
        assert option != 'sideSteps' or key == 'b23'
    if p['manualHingeOption']:
        assert seconds(p['manualHingeOption'],p) == seconds('wallHinge',p)
    print(key,total)
p = plans['balance5']
assert p['hidden'] and p['requires'] == candidate('toeTaps')['requires']
assert p['steps'] == ['weightShift','tandem','toeTaps','tandem','toeTaps']
total = candidate('weightShift')['optionalSeconds'] + sum(seconds(m,p) for m in p['steps'][1:])
assert total + 4*p['transitionSeconds'] == p['totalSeconds'] == 300
print('balance5',300)
