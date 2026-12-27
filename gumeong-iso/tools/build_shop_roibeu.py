import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *

wood, edge, cream = mat('9A6A42'), mat('74492D'), mat('F8E9CF')
tan = gold = mat('CD9557', METAL)


def travel(light, w=1.02):
    # 공용 여행 가방의 두 띠가 몸통보다 .025 더 나와 있다.
    with at(z=.025):
        duffel(w, .31, cream if light else wood, wood if light else tan, gold)


L = 3.3
with counter(-2.2, .1, 0, L):
    box(1.34, L-.01, .22, edge)
    box(1.29, L-.07, 1.4, wood, z=.18)
    box(1.41, .96, 1.55, wood, x=-1.27, y=L/2-.51)
    with at(.645, 0, .88, turn=90):
        for i in range(3):
            x = (i-1)*1.05
            box(.95, .055, 1.09, cream, .025, .02, x=x, z=-.545, seg=1)
            frame(.97, 1.11, .033, edge, .045, x=x)
    box(.99, .05, 1.09, cream, .025, .02, y=-L/2+.035, z=.335)
    frame(1.03, 1.11, .033, edge, .045, y=-L/2+.03, z=.88)
    counter_top(wood, r=.11, length=L)
    with at(-.13, -.95, COUNTER_H): register('3A3532', '693C26')
    with at(.35, .1, COUNTER_H): reader('3A3532')
    with at(0, 1.02, COUNTER_H, turn=90): travel(True, .9)


def rack(w, levels):
    for x in (-w/2+.07, w/2-.07):
        for y in (-.49, .49):
            box(.14, .14, levels[-1]+.14, edge, .04, .025, x=x, y=y, seg=2)
    for z in levels:
        box(w-.12, 1.06, .13, wood, .06, .03, z=z-.13, seg=2)


with at(*BACK_A):
    rack(2.64, (.35, 2.75))
    for s, c in ((-1, edge), (1, cream)):
        with at(.57*s, 0, .35):
            suitcase(.95, .65, 1.72, c, wood if s < 0 else tan, gold, False)
    with at(-.56, 0, 2.75): travel(False)
    with at(.56, 0, 2.75): suitcase(.77, .48, .86, cream, tan, gold)

with at(*BACK_B):
    rack(2.48, (.31, 1.45, 2.59))
    for i, z in enumerate((.31, 1.45, 2.59)):
        with at(-.51, 0, z): travel(i > 0, 1)
        with at(.55, 0, z): tote(.85, .5, .6, cream if i == 1 else wood, edge, gold)

with at(2.75, -3.6, 0):
    rack(3.06, (.19, 1.12))
    for i, z in enumerate((.19, 1.12)):
        for s in (-1, 1):
            with at(.65*s, 0, z, turn=180 if s == (-1)**i else 0):
                if i == 1:
                    travel(s > 0)
                else:
                    flap(1.04, .56, .49, cream if i and s < 0 else wood, gold, edge, 'loop')

# 골목 앞쪽: 여행 가방이 줄지어 선 긴 낮은 단
with at(-1.45, -3.55, 0):
    box(4.7, 1.5, .24, wood, .09)
    box(4.4, 1.2, .04, edge, .06, .015, z=.235)
    for i, (w, h, c, t) in enumerate(((.95, 1.5, edge, wood), (.8, 1.05, cream, tan), (.95, 1.35, wood, edge), (.75, .82, cream, tan))):
        with at(-1.72+i*1.12, .05*(-1)**i, .27): suitcase(w, .55, h, c, t, gold, i != 3)

sign(rr(2.02, 1.28, .15), edge, cream, wood)
finish('roibeu')
