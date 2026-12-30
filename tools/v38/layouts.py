"""Round 38: the speech bubble on 06 has one tight corner, next to the person speaking."""


def customize(data):
    for kind in ('pro', 'se'):
        items = data['6' + kind]['items']
        bubble = [i for i in items if i.get('edge') and not i.get('key')]
        assert len(bubble) == 1
        bubble[0]['tail'] = 6
