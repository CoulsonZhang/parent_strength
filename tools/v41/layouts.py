"""Round 41: the corrections of COPY41.md. Keys never change. Runs after tools/v40.
To apply to an already compiled file: python3 tools/v41/layouts.py"""
import json
import runpy
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
width = runpy.run_path(str(ROOT / 'tools/v40/layouts.py'))['width']

WORDS = {
    5: ('练的时候，我说您做', '练的时候，我提醒您'),
    72: ('接上家里人以后\n这里能看到练没练', '家里人同意以后\n这里能看到练没练'),
    76: ('只看得到哪天练、练多久、做完没有\n哪里不舒服，谁也看不到',
         '只能看哪天练、练多久、做完没有\n哪里不舒服，不会给家里人看\n以后再有人来，也要您点头\n哪天不想给看了，随时能关'),
    90: ('记录暂时打不开', '练习记录暂时打不开'),
}
OFFLINE = [('现在没有网', '现在看不到新记录'), ('看不到新消息，连上网再看', '下面是上次看到的，过一会儿再试')]


def change(page, old, new, centred, screen):
    item, = [i for i in page['items'] if i.get('text') == old]
    lines, size = item['lines'], item['size']
    step = lines[1][3] - lines[0][3] if len(lines) > 1 else 0
    middle = lines[0][1] + lines[0][2] / 2
    rows = []
    for n, words in enumerate(new.split('\n')):
        w = width(words, size, '', 0)
        rows.append([words, round(middle - w / 2, 2) if centred else lines[0][1], w, round(lines[0][3] + n * step, 2)])
        assert rows[-1][1] >= 14 and rows[-1][1] + w <= screen - 14, words
    item['h'] = round(item['h'] + step * (len(rows) - len(lines)), 2)
    item.update(text=new, lines=rows, w=max(r[2] for r in rows), x=min(r[1] for r in rows))
    below = [i['y'] for i in page['items'] if i.get('button') and i['y'] > item['y']]
    assert item['y'] + item['h'] < min(below), new


def customize(data):
    for kind, screen in (('pro', 393), ('se', 375)):
        for id, (old, new) in WORDS.items():
            if f'{id}{kind}' in data:
                change(data[f'{id}{kind}'], old, new, True, screen)
        for old, new in OFFLINE:
            change(data[f'95{kind}'], old, new, False, screen)


if __name__ == '__main__':
    path = ROOT / 'design/ParentStrength/Resources/Windows.json'
    pages = json.loads(path.read_text())
    keys = lambda: {n: [(i.get('key'), i.get('button')) for i in p['items']] for n, p in pages.items()}
    kept = keys()
    customize(pages)
    assert keys() == kept
    path.write_text(json.dumps(pages, ensure_ascii=False, separators=(',', ':')))
