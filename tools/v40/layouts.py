"""Round 40: the merged words of COPY40-MERGED.md. Only `text`, `lines` and positions change.

`key` never changes: the app decides what a button does by its key, so a new label must not touch it.
Applied by tools/v28/compile.py. To apply to an already compiled file: python3 tools/v40/layouts.py"""
import json
import re
from pathlib import Path

WORDS = {
    1: [('您好，欢迎您', '您好，咱们一起练')],
    4: [('请一位陪您练', '想请谁陪您练？')],
    5: [('练的时候，我会说话', '练的时候，我说您做'), ('想先听听，就点一下', '想先听听我的声音吗？')],
    31: [('退回去，还是做吧', '还是做刚才那个')],
    33: [('今天不练了', '今天先歇着'), ('告诉家里人一声。\n一直不好，去看医生。', '跟家里人说一声。\n一直不见好，就去看医生。')],
    41: [('哪里不舒服吗？', '有哪里不舒服吗？')],
    42: [('是哪里？', '哪里不舒服？'), ('其他地方', '别的地方')],
    65: [('上次不舒服停了\n今天好了吗？', '上次您不太舒服\n今天好了吗？')],
    72: [('接上家里人\n这里就有TA的窗', '接上家里人以后\n这里能看到练没练'), ('选错了？我是长辈', '我是长辈，自己练')],
    73: [('这是谁的窗？', '想邀请谁？')],
    74: [('扫不了，就在妈妈手机上输入数字', '扫不了？在妈妈手机上输这些数字'), ('10 分钟内有效', '10 分钟内都能用')],
    76: [('只看得到哪天练、练多久、做完没有\n不舒服，谁也看不到', '只看得到哪天练、练多久、做完没有\n哪里不舒服，谁也看不到')],
    92: [('没有共享练习', '还没给您看')],
    96: [('要停哪个？', '想怎么停？'), ('只是这个动作', '只跳过这个动作'), ('今天都不练了', '今天就练到这里')],
}
LEFT, RIGHT = {(73, '想邀请谁？')}, {(92, '还没给您看')}


def width(text, size, old, old_width):
    """Chinese characters are one size wide. Digits and spaces are taken from the measured line they replace."""
    latin = lambda s: re.sub(r'[^\x00-\x7f]', '', s)
    han = lambda s: len(re.sub(r'[\x00-\x7f]', '', s))
    if latin(text):
        assert latin(text) == latin(old), text
        return old_width + (han(text) - han(old)) * size
    return han(text) * size


def customize(data):
    for id, edits in WORDS.items():
        for kind in ('pro', 'se'):
            page = data.get(f'{id}{kind}')
            if not page:
                continue
            for old, new in edits:
                found = [i for i in page['items'] if i.get('text') == old]
                assert len(found) == 1, (id, kind, old, len(found))
                item = found[0]
                move = 0 if (id, new) in LEFT else 1 if (id, new) in RIGHT else .5
                before = item['w']
                lines = item['lines']
                assert len(lines) == new.count('\n') + 1
                for line, words in zip(lines, new.split('\n')):
                    w = width(words, item['size'], line[0], line[2])
                    line[0], line[1], line[2] = words, round(line[1] - (w - line[2]) * move, 2), round(w, 2)
                item['text'], item['w'] = new, max(line[2] for line in lines)
                delta = item['w'] - before
                item['x'] = round(item['x'] - delta * move, 2)
                # A label that has its own narrow box takes the box along.
                if abs(item['box'][1] - before) < 1:
                    item['box'] = [round(item['box'][0] - delta * move, 2), round(item['box'][1] + delta, 2)]
                # An icon and its words are centred on the button together.
                button = next((i for i in page['items'] if i.get('button') and i.get('key') == item.get('key')), None) if item.get('key') else None
                if button:
                    for icon in page['items']:
                        if icon.get('key') == item['key'] and icon.get('name', '').startswith('icon_') and icon['x'] < item['x'] + delta:
                            icon['x'] = round(icon['x'] - delta * move, 3)
                    assert item['x'] >= button['x'] + 10 and item['x'] + item['w'] <= button['x'] + button['w'] - 10, new
                assert item['x'] >= 14 and item['x'] + item['w'] <= (393 if kind == 'pro' else 375) - 14, (id, kind, new)


if __name__ == '__main__':
    path = Path(__file__).resolve().parents[2] / 'design/ParentStrength/Resources/Windows.json'
    pages = json.loads(path.read_text())
    keys = lambda: {n: [(i.get('key'), i.get('button')) for i in p['items']] for n, p in pages.items()}
    kept = keys()
    customize(pages)
    assert keys() == kept
    path.write_text(json.dumps(pages, ensure_ascii=False, separators=(',', ':')))
