"""Round 84: 120 is one button, on page 32, and no longer repeated in words or on page 33.
Runs after tools/v41. To apply to an already compiled file: python3 tools/v84/layouts.py"""
import json
import runpy
from copy import deepcopy
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
change = runpy.run_path(str(ROOT / 'tools/v41/layouts.py'))['change']
INK = '#17243A'


def customize(data):
    for kind, screen, top in (('pro', 393, 665), ('se', 375, 524)):
        page = data[f'32{kind}']
        change(page, '先坐稳', '先坐稳，歇一会儿', True, screen)
        # The signs stay, with what to do about them. Dark like other words: the button alone is red.
        change(page, '胸口痛、喘不上气、快要晕倒\n马上打 120', '胸口痛、喘不上气、快要晕倒\n就按红按钮', True, screen)
        next(i for i in page['items'] if i.get('index') == 1 and 'text' in i)['colour'] = INK

        # 33: the call button gives way to 还是不舒服, as on page 86. It opens page 32, where the call button is.
        items = data[f'33{kind}']['items']
        at = next(n for n, i in enumerate(items) if i.get('key') == '拨打 120')
        items[:] = [i for i in items if i.get('key') != '拨打 120']
        group = [deepcopy(i) for i in data[f'86{kind}']['items'] if i.get('key') == '还是不舒服']
        assert len(group) == 3
        dy = top - next(i for i in group if i.get('button'))['y']
        for z, item in enumerate(group, 4):
            item['y'] += dy
            item['z'] = z
            for line in item.get('lines', []):
                line[3] += dy
            if 'text' in item:
                item['index'] = 2
        items[at:at] = group


if __name__ == '__main__':
    path = ROOT / 'design/ParentStrength/Resources/Windows.json'
    pages = json.loads(path.read_text())
    before = deepcopy(pages)
    customize(pages)
    assert {n for n in pages if pages[n] != before[n]} == {'32pro', '32se', '33pro', '33se'}
    path.write_text(json.dumps(pages, ensure_ascii=False, separators=(',', ':')))
