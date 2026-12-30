"""Round 34: layout changes from DESIGN33.md, applied by tools/v28/compile.py after rounds 30 and 31."""
from copy import deepcopy


def move(item, dy):
    item['y'] += dy
    for line in item.get('lines', []):
        line[3] += dy


def customize(data):
    for kind, top in dict(pro=632, se=499).items():
        # 86: the red outlined button of the pause page, above 知道了. Same number of characters, so nothing is measured again.
        page = data['86' + kind]['items']
        group = [deepcopy(i) for i in data['30' + kind]['items'] if i.get('key') == '身体不舒服']
        dy = top - next(i for i in group if i.get('button'))['y']
        for item in group:
            move(item, dy)
            item['key'] = '还是不舒服'
            if 'text' in item:
                item['text'] = item['lines'][0][0] = '还是不舒服'
                item['index'] = 3
            page.append(item)

        # 11: numbered from top to bottom, and read in that order. Nothing moves.
        page = data['11' + kind]['items']
        plates = sorted((i for i in page if i.get('edge') and not i.get('key')), key=lambda i: i['y'])
        order = []
        for number, plate in enumerate(plates, 1):
            inside = [i for i in page if plate['x'] <= i['x'] and i['x'] + i['w'] <= plate['x'] + plate['w'] and plate['y'] <= i['y'] and i['y'] + i['h'] <= plate['y'] + plate['h']]
            for item in inside:
                if item.get('text', '').isdigit() and item['text'] != str(number):
                    item['text'] = item['lines'][0][0] = str(number)
            order += inside
        first = min(page.index(i) for i in order)
        assert len(order) == 12 and sorted(page.index(i) for i in order) == list(range(first, first + 12))
        page[first:first + 12] = order
