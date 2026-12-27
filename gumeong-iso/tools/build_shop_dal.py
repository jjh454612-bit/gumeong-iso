"""달다방 (최고급): 밤하늘의 카페. 사람이 앉을 만한 금빛 초승달이 무대에 걸리고 별 전등이 매달린다."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_cafe import *

NIGHT, INDIGO, GOLD, MILK = mat('26315F'), mat('3B4A86'), mat('E3B84F', METAL), mat('FBF0D8')
GLOW, SOFT = mat('FFE07A', LIT), mat('F2D9A0')


def star(r, k=.5, n=5):
    return [(r*(1 if i % 2 == 0 else k)*cos(pi/2+pi*i/n), r*(1 if i % 2 == 0 else k)*sin(pi/2+pi*i/n)) for i in range(2*n)]


def crescent(r, thick, n=26):
    """왼쪽 아래로 부푼 통통한 초승달. 양 끝으로 갈수록 가늘어진다"""
    arc_ = [radians(62+268*i/n) for i in range(n+1)]
    tube([(r*cos(a), 0, r*sin(a)) for a in arc_], [max(.05, thick*max(0, sin(pi*i/n))**.75) for i in range(n+1)], GOLD, 16)


L = 3.0
with counter(-2.35, .35, 0, L):
    box(COUNTER_D-.05, L-.05, 1.56, MILK, .2, seg=5)
    for z in (0, 1.42): box(COUNTER_D+.03, L+.03, .12, GOLD, .23, z=z, seg=5)
    with at(COUNTER_D/2-.02, 0, .8, turn=90):
        for x in (-.85, 0, .85): slab([(x+u, v) for u, v in star(.32)], .09, GOLD, .02)
    counter_top(NIGHT, r=.26, ret=False, length=L)
    with at(-.1, -.1, COUNTER_H): register('E3B84F')
    with at(.32, -.98, COUNTER_H): reader('E3B84F')
    with at(-.02, .86, COUNTER_H, turn=-90, size=.92): machine(INDIGO)

# 무대: 초승달 의자
with at(1.75, 1.55):
    t = stage(2.0, NIGHT, GOLD, MILK)
    with at(z=t, turn=38), hero():
        with at(0, 0, 1.78):
            crescent(1.28, .52)
        with at(.12, 0, .74):
            box(1.15, .82, .24, MILK, .2, .12)
        for x, y, r in ((1.35, -.65, .3), (-1.25, -.75, .24)):
            with at(x, y, r*.85, turn=-12): slab(star(r), .16, GLOW, .05)
# 앉는 자리: 등을 맞대지 않고 모서리를 감싼 소파
with at(-2.6, -3.55, 0, turn=180): sofa(2.6, NIGHT, GOLD, MILK)
with at(-2.6, -2.05):
    h = round_table(.62, MILK, GOLD, .82)
    with at(-.2, .1, h): mug(MILK)
    with at(.22, -.12, h): cake(SOFT, MILK)
with at(2.6, -3.5, 0, turn=180): sofa(2.6, MILK, GOLD, INDIGO)
with at(2.6, -1.95):
    h = round_table(.62, NIGHT, GOLD, .82)
    with at(-.2, .1, h): mug(MILK)
    with at(.22, -.1, h): mug(MILK)
with at(.05, -3.55):
    for x, c in ((-.0, GOLD),):
        disc(.42, .1, c); disc(.07, 2.3, c, z=.05, seg=10)
        with at(0, 0, 2.45, turn=38): slab(star(.5), .3, GLOW, .1)

DOME = [(4.5, 4.5)]+[(2.35+1.9*cos(pi*i/12), 4.5+.55*sin(pi*i/12)) for i in range(1, 12)]+[(-2.35+1.9*cos(pi*i/12), 4.5+.8*sin(pi*i/12)) for i in range(1, 12)]+[(-4.5, 4.5)]
def wall():
    back_wall(NIGHT, GOLD, INDIGO, DOME)
    wall_sign([(1.02*cos(2*pi*i/28), .55*sin(2*pi*i/28)) for i in range(28)], GOLD, MILK)
    with at(-2.35, 4.14, 4.68): slab(star(.34), .14, GLOW, .03)
    for i, (x, z, r) in enumerate(((.45, 3.2, .16), (.25, 2.2, .1), (.7, 1.5, .13), (1.95, 3.5, .1), (3.1, 3.3, .15), (3.55, 2.3, .1), (-3.6, 1.8, .12), (-2.6, 1.3, .1), (-1.3, 1.9, .14))):
        with at(x, 4.24, z): slab(star(r), .07, GLOW, .012)


finish('dal', floor=lambda: floor(NIGHT, [MILK, INDIGO], 6, GOLD), wall=wall)
