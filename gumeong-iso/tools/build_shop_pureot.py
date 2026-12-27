"""푸렀다 (고급): 엉킨 매듭을 풀어낸 느낌. 하늘색과 흰색, 리본, 말랑한 주머니 가방."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *

SKY, DEEP, WHITE = mat('A9CDEA'), mat('7FAFD8'), mat('FBFAF5')
PALE, SILVER, GOLD = mat('D8E8F4'), mat('E9EDF0', GLOSS), mat('E3C67E', METAL)
BAGS = (SKY, WHITE, DEEP)


def ribbon(s, color, tails=True):
    """앞면(-y)에 붙는 리본. 가운데가 원점, s는 폭"""
    for k in (-1, 1):
        loop = flow([(0, 0, 0), (k*s*.2, -.03, s*.17), (k*s*.42, -.05, s*.24), (k*s*.53, -.04, s*.08), (k*s*.42, -.01, -s*.09), (k*s*.2, 0, -s*.05), (0, 0, 0)], 2)
        tube(loop, [s*(.05+.035*sin(pi*i/(len(loop)-1))) for i in range(len(loop))], color, 7)
        if tails:
            tube([(0, 0, 0), (k*s*.14, -.02, -s*.2), (k*s*.24, 0, -s*.42)], [s*.05, s*.065, s*.05], color, 8)
    ball(s*.11, color, 0, -.03, 0, 10)


def item(i, s=1):
    c = BAGS[i % 3]
    t = WHITE if c != WHITE else DEEP
    k = i % 4
    with at(size=s):
        if k in (0, 3): pouch(.82, c, t)
        elif k == 1: tote(.86, .46, .62, c, t, GOLD)
        else: flap(.9, .4, .58, c, GOLD, t if c == WHITE else c, 'loop')


def ladder(y, h, w, x, turns=1.5):
    """풀린 끈처럼 꼬인 옆 다리"""
    for p in (0, pi):
        tube([(x, y+w*cos(p+2*pi*i/14*turns), .1+h*i/14) for i in range(15)], .075, DEEP if p else SKY, 6)
    for s in (-1, 1):
        ball(.12, SKY, x, y+s*w, .12, 10)
        ball(.105, SKY, x, y+s*w, h+.1, 10)


L = 3.3
with counter(-2.2, .1, 0, L):
    box(COUNTER_D-.02, L-.02, .2, WHITE, .3, .05, seg=5)
    box(COUNTER_D-.12, L-.12, 1.45, SKY, .28, .05, z=.14, seg=5)
    box(1.4, .9, 1.5, SKY, .2, .05, x=-1.25, y=L/2-.53, z=.02, seg=5)
    counter_top(WHITE, r=.32, length=L)
    # 앞면에 늘어진 끈과 가운데 리본
    with at(COUNTER_D/2-.06, 0, 0, turn=90):
        for s in (-1, 1):
            tube([(s*(.0+1.42*i/12), -.05, 1.28-.3*sin(pi*i/12)) for i in range(13)], .06, WHITE, 8)
            tube([(s*(.0+1.42*i/12), -.04, 1.02-.26*sin(pi*i/12)) for i in range(13)], .045, PALE, 8)
            ball(.1, WHITE, s*1.42, -.03, 1.28, 10)
        with at(0, -.1, 1.12): ribbon(1.05, WHITE)
    with at(0, -L/2+.06, 0):
        tube([(-.5+1.0*i/10, -.04, 1.28-.22*sin(pi*i/10)) for i in range(11)], .06, WHITE, 8)
    with at(-.12, -.9, COUNTER_H): register('6F8FB0')
    with at(.3, 1.0, COUNTER_H): reader('6F8FB0')
    with at(0, .1, COUNTER_H): item(0, .8)

# 뒤쪽: 큰 리본 아치 선반
with at(*BACK_A):
    w = 2.5
    for z in (.32, 1.42, 2.5):
        box(w, 1.0, .14, WHITE, .16, .05, z=z)
        tube([(-w/2+.12, -.5, z+.07), (w/2-.12, -.5, z+.07)], .035, SKY, 6)
    for s in (-1, 1):
        for y in (-.32, .32):
            tube(flow([(s*(w/2-.05), y, .06), (s*(w/2+.0), y, 1.2), (s*(w/2-.03), y, 2.6), (s*.95, y, 3.2), (s*.5, y, 3.5), (0, y, 3.58)], 2), .085, WHITE, 7)
    with at(0, -.36, 3.55): ribbon(1.5, SKY)
    for r, z in enumerate((.46, 1.56, 2.64)):
        n = 3 if r < 2 else 2
        for i in range(n):
            with at((i-(n-1)/2)*.8, -.06, z): item(i+r*2 if r < 2 else i*3, .86 if r < 2 else .8)

# 뒤쪽: 꼬인 다리 선반
with at(*BACK_B):
    w = 2.35
    for s in (-1, 1): ladder(0, 3.0, .36, s*w/2)
    for r, z in enumerate((.42, 1.4, 2.38)):
        box(w+.05, .98, .13, WHITE, .14, .05, z=z)
        for i in range(2):
            with at((i-.5)*1.0, -.04, z+.13): item(i+r+1, .82 if r < 2 else 1)

# 골목 입구: 끈을 꼬아 만든 아치와 큰 리본. 손님이 밑으로 걸어 들어간다
for k in (0, pi):
    way = flow([(4.1, -2.55, 0), (4.1, -2.6, 1.6), (4.1, -2.1, 3.0), (4.1, -.9, 3.85), (4.1, .2, 4.05), (4.1, 1.3, 3.85), (4.1, 2.35, 3.0), (4.1, 2.75, 1.6), (4.1, 2.7, 0)], 4)
    tube([(x+.11*cos(i*.75+k), y+.11*sin(i*.75+k)*min(1, abs(y)), z+.11*sin(i*.75+k)*(1 if z > .3 else 0)) for i, (x, y, z) in enumerate(way)], .1, SKY if k else WHITE, 7)
for y in (-2.55, 2.7): disc(.3, .14, WHITE, 4.1, y, 0)
with at(4.24, .15, 4.05, turn=90): ribbon(2.0, SKY)

# 골목 앞쪽 낮은 두 단 (양쪽에서 보임)
with at(2.0, -3.6, 0):
    w = 2.8
    for s in (-1, 1): ladder(0, 1.5, .42, s*w/2, .5)
    for z in (.42, 1.38): box(w+.05, 1.15, .14, WHITE, .16, .05, z=z)
    for i, (x, t) in enumerate(((-.88, 0), (0, 180), (.88, 0))):
        with at(x, 0, 1.52, turn=t): item((2, 0, 1)[i], 1.05)
    for i, (x, t) in enumerate(((-.7, 180), (.7, 0))):
        with at(x, 0, .56, turn=t): item((1, 2)[i], 1.0)

# 끈에 매단 걸이
with at(-.95, -3.55, 0, turn=20):
    disc(.72, .16, WHITE, e=.05)
    disc(.5, .1, SKY, z=.14)
    tube([(0, 0, .2), (0, 0, 2.55)], .07, WHITE, 10)
    ball(.14, SKY, 0, 0, 2.66, 12)
    for a in range(4):
        with at(0, 0, 2.35, turn=90*a):
            tube([(0, 0, 0), (0, -.3, .08), (0, -.55, .02), (0, -.62, -.06)], .045, WHITE, 6)
            low = a % 2
            z = -1.05-.55*low
            with at(0, -.5, z):
                flap(.8, .34, .56, WHITE if low else SKY, GOLD, DEEP if not low else WHITE, 'none')
                top = -.05-z
                for s in (-1, 1):
                    tube([(s*.32, 0, .5), (s*.17, 0, .5+(top-.5)*.55), (0, -.08, top)], .03, DEEP, 6)

# 골목 안쪽 낮은 받침
with at(-3.3, -3.4, 0):
    disc(.95, .5, WHITE, e=.06, seg=28)
    disc(.98, .08, SKY, z=.38, seg=28)
    for i, (x, y) in enumerate(((-.42, .1), (.42, -.05))):
        with at(x, y, .5, turn=15): item((2, 1)[i], .85)

outline = rr(1.95, 1.2, .3, 3)
sign(outline, SKY, WHITE, DEEP, WHITE)
with piece(2), at(SIGN[0], SIGN[1], 1.65+1.2+.1, turn=45):
    with at(0, -.06, .05): ribbon(1.15, DEEP)
finish('pureot', floor=lambda: floor(DEEP, [WHITE, PALE], 6))
