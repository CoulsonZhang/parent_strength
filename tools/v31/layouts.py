"""Rounds 30 and 31: layout changes from REVIEW29 and REVIEW30, applied by tools/v28/compile.py after the exported designs."""
from copy import deepcopy

SCREEN = dict(pro=393, se=375)


def move(item, dy=0, dx=0):
    item['x'] += dx
    item['y'] += dy
    for line in item.get('lines', []):
        line[1] += dx
        line[3] += dy
    if 'box' in item:
        item['box'][0] += dx


def write(item, text, middle, baselines=None):
    """New words in an existing label. Chinese characters are as wide as the type size."""
    size = item['size']
    rows = text.split('\n')
    old = [line[3] for line in item['lines']]
    baselines = baselines or old
    item['text'] = text
    item['lines'] = [[row, middle - len(row) * size / 2, len(row) * size, base] for row, base in zip(rows, baselines)]
    item['w'] = max(line[2] for line in item['lines'])
    item['x'] = middle - item['w'] / 2


def find(items, text):
    return next(i for i in items if i.get('text') == text)


def customize(data):
    for kind, width in SCREEN.items():
        middle = width / 2

        # 31b (stored as 96): the unwell button from the pause page, under the two choices.
        page = data['96' + kind]['items']
        gap = 82 if kind == 'pro' else 70
        for item in page:
            if item.get('key') in ('只是这个动作', '今天都不练了'):
                move(item, -gap)
        write(find(page, '不练哪个？'), '要停哪个？', middle)
        for item in deepcopy(data['30' + kind]['items']):
            if item.get('key') == '身体不舒服':
                item['z'] += 2
                if 'index' in item:
                    item['index'] = 4
                page.append(item)

        # 65: an answer that cannot be read as "No, I'm better".
        page = data['65' + kind]['items']
        old, new = '没有，已经好了', '已经好了，可以练'
        write(find(page, old), new, middle)
        for item in page:
            if item.get('key') == old:
                item['key'] = new

        # 63: the library asks for a day between sessions.
        write(find(data['63' + kind]['items'], '今天练过了\n明天再练更好'), '今天练过了\n歇一天，再练更好', middle)

        # 11: ask for the steady table. The right edge stays, the label grows to the left.
        page = data['11' + kind]['items']
        label = find(page, '哑铃和水')
        grow = 4 * label['size']
        x = label['box'][0]
        for item in page:
            if item is label:
                continue
            if item['y'] >= label['y'] - 12 and item['y'] < label['y'] + 12 and x - 1 <= item['x'] < x + 40:
                move(item, dx=-grow)
                if item.get('edge'):
                    item['w'] += grow
        text = '稳桌子、哑铃、水'
        label['x'] -= grow
        label['w'] = len(text) * label['size']
        label['box'] = [x - grow, label['box'][1] + grow]
        label['text'] = text
        label['lines'] = [[text, label['lines'][0][1] - grow, label['w'], label['lines'][0][3]]]

        # 97: the second failure must not promise that another tap is enough.
        page = data['97' + kind]['items']
        write(find(page, '还没记好'), '还是没记上', middle)
        write(find(page, '先别关，再点一次就行'), '可以再试，也可以先回首页', middle)

        # 91: check the digits first, before asking for a new code.
        page = data['91' + kind]['items']
        note = find(page, '请家里人换一个新的，再输一次')
        base, down = (270, 16) if kind == 'pro' else (156.5, 26)
        for item in page:
            if item.get('role') == 'digit' or (item.get('key') and item['key'] not in ('返回', '接上')):
                move(item, down)
        write(note, '对一遍，再输一次。\n还不行，请家里人换新的', middle, [base, base + 27])
        note['step'] = 27
        note['h'] = 56.5

        # 29: one line, clear of every head. Above the picture's figures on Pro, in the blank band below it on SE.
        page = data['29' + kind]['items']
        note = find(page, '声音太小\n按侧面的键')
        icon = next(i for i in page if i.get('name') == 'icon_sound')
        plate = next(i for i in page if i.get('edge') == '#BC452A')
        text, size, high = '声音太小，按音量键', 28, 44
        wide = 50 + len(text) * size + 14
        left, top = (16, 62) if kind == 'pro' else ((width - wide) / 2, 457)
        plate.update(x=left, y=top, w=wide, h=high, radius=20)
        icon.update(x=left + 12, y=top + 7)
        note.update(text=text, size=size, x=left + 50, y=top + 2, w=len(text) * size, h=39, step=39.2,
                    box=[left + 50, len(text) * size], lines=[[text, left + 50, len(text) * size, top + 32]])

    # 72 on a small phone: a 150 pt window, 20 pt under the status bar, and all three buttons without scrolling.
    page = deepcopy(data['72pro'])
    bottom = 667 - 16 - 814
    for item in page['items']:
        if item.get('name') == 'pane_ghost':
            item.update(w=172.5, h=150, x=(375 - 172.5) / 2, y=40)
        elif item.get('key'):
            if item.get('button'):
                item['w'] -= 18
                item['y'] += bottom
            else:
                move(item, bottom, -9)
        else:
            move(item, -216, -9)
        if 'box' in item:
            item['box'] = [20, 335]
    data['72se'] = page

    for name in ('11', '29', '63', '65', '72', '91', '96', '97'):
        for item in data[name + 'pro']['items'] + data[name + 'se']['items']:
            for key in ('x', 'y', 'w', 'h'):
                item[key] = round(item[key], 3)
            for line in item.get('lines', []):
                line[1:] = [round(v, 2) for v in line[1:]]
