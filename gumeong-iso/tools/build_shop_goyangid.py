"""고양이드 (최고급): 짙은 보라 벨벳과 금색. 캣타워 같은 둥근 발판과 꼬리처럼 휘어진 걸이."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *

VELVET, DEEP, GOLD = mat('5B2C7D', MATTE), mat('3C1B57', MATTE), mat('DDB65C', METAL)
CREAM, PLUM = mat('F6EBD8'), mat('6E3A6E')
KIND = (VELVET, CREAM, PLUM)


def cat_line(w, h, ear=.26):
    """고양이 머리 윤곽 (가운데 0,0)"""
    a, b = w/2, h/2
    right = [(a*.6, -b*.93), (a*.95, -b*.5), (a, 0), (a*.95, b*.5), (a*.88, b*.92), (a*.76, b+ear), (a*.5, b*1.06), (a*.28, b*.95)]
    return smooth([(0, -b)]+right+[(0, b*.93)]+[(-x, z) for x, z in reversed(right)], 3)


def item(i, k='flap', s=1):
    c = KIND[i % 3]
    with at(size=s):
        if k == 'tote': tote(.88, .46, .64, c, c, GOLD, GOLD)
        else: flap(.96, .42, .62, c, GOLD, c, 'chain' if k == 'chain' else 'none')


def perch(r, z, x=0, y=0):
    """금색 테를 두른 벨벳 발판. 윗면 높이를 돌려준다"""
    disc(r, .14, GOLD, x, y, z, .05, 26)
    lathe([(r*.93, z+.1), (r*.95, z+.18), (r*.88, z+.24), (r*.6, z+.25), (.01, z+.25)], VELVET, 26, x, y)
    return z+.245


def tail(points, r=.075):
    if len(points) < 12: points = flow(points, 3)
    n = len(points)
    tube(points, [r*(1-.35*i/(n-1)) for i in range(n)], GOLD, 10)
    ball(r*1.0, GOLD, *points[-1], seg=10)


def curl(cx, cz, r, turns=1.35, start=-pi/2, way=1, y=0, n=22):
    """꼬리처럼 말린 끝"""
    return [(cx+way*r*(1-.72*i/(n-1))*cos(start+turns*2*pi*i/(n-1)), y, cz+r*(1-.72*i/(n-1))*sin(start+turns*2*pi*i/(n-1))) for i in range(n)]


L = 3.2
with counter(-2.2, 1.0, 0, L):
    box(COUNTER_D-.02, L-.02, .2, GOLD, .4, .05, seg=6)
    box(COUNTER_D-.12, L-.12, 1.45, VELVET, .38, .05, z=.14, seg=6)
    box(1.4, .9, 1.5, VELVET, .28, .05, x=-1.25, y=L/2-.53, z=.02, seg=5)
    box(COUNTER_D+.1, L+.1, .08, GOLD, .44, .03, z=COUNTER_H-.23, seg=6)
    counter_top(DEEP, r=.44, length=L)
    with at(COUNTER_D/2-.05, 0, .64, turn=90):
        tube([(x, -.01, z) for x, z in cat_line(1.4, .84, .4)], .035, GOLD, 6, True)
        for s in (-1, 1):
            for k in (-1, 0, 1):
                tube([(s*.26, -.01, -.03+.07*k), (s*.54, -.01, -.02+.17*k)], .022, GOLD, 6)
        ball(.07, GOLD, 0, -.02, .0, 10)
    with at(-.12, -.85, COUNTER_H): register('4A3558')
    with at(.3, .95, COUNTER_H): reader('B99142')
    with at(.02, .12, COUNTER_H): item(1, s=.8)

# 무대: 숨숨집이 달린 캣타워 꼭대기에 대표 가방 하나를 크게
with at(1.75, 2.05, 0):
    t = stage(2.05, VELVET, GOLD, DEEP)
    with at(0, 0, t, turn=35):
        disc(.78, 1.05, VELVET, e=.12, seg=28)
        with at(0, -.76, .53):
            tube([(.34*cos(2*pi*i/20), 0, .34*sin(2*pi*i/20)) for i in range(20)], .055, GOLD, 8, True)
            slab([(.33*cos(2*pi*i/20), .33*sin(2*pi*i/20)) for i in range(20)], .1, mat('1E0E2E', MATTE), .01, .0)
        k = perch(1.12, 1.03)
        with at(0, 0, k), hero(): item(1, s=1.8)
    # 무대를 감아 오르는 꼬리
    with at(.98, .92, t):
        pole = [(0, 0, 0), (.1, 0, .5), (0, 0, 1.1), (-.1, 0, 1.7)]
        tail(pole+curl(-.42, 2.12, .44, 1.2, -.6), .11)
# 옆 발판 하나
with at(-2.3, -3.2, 0):
    disc(.42, .12, GOLD, e=.04)
    tube([(0, 0, .1), (0, 0, .85)], .15, CREAM, 14)
    for z in (.2, .5, .78): disc(.19, .07, GOLD, z=z, seg=16)
    t = perch(.78, .82)
    with at(0, 0, t, turn=30): item(2, 'chain')
# 손님 자리: 등받이에 고양이 귀가 솟은 소파. 계산대를 바라본다
with at(3.7, -1.62, 0, turn=-90):
    sofa(2.3, PLUM, GOLD, CREAM)
    for s in (-1, 1):
        with at(s*.7, .48, 1.4):
            slab([(-.32, -.1), (.32, -.1), (s*.1+.11, .38), (s*.1, .44), (s*.1-.11, .38)], .24, PLUM, .025)
with at(1.95, -1.62, 0):
    t = tea_table(.6, .7, DEEP, GOLD)
    with at(0, 0, t, turn=60): item(0, s=.62)

# 앞쪽 모서리: 꼬리 걸이
with at(.6, -3.5, 0, turn=70):
    disc(.4, .16, GOLD, e=.05)
    tube([(0, 0, .1), (0, 0, .5)], .12, GOLD, 12)
    t = perch(.88, .45)
    with at(0, -.45, t, turn=0): item(1, s=.76)
    with at(0, .45, t, turn=180): item(2, s=.76)
    tube([(0, 0, t-.05), (0, 0, 2.55)], .075, GOLD, 10)
    ball(.13, GOLD, 0, 0, 2.68, 12)
    for a in (0, 180):
        with at(0, 0, 2.2, turn=a):
            tail([(.0, 0, 0), (.25, 0, .22), (.55, 0, .25), (.74, 0, .08), (.7, 0, -.1), (.58, 0, -.08)], .06)
            with at(.72, 0, -1.12, turn=90):
                flap(.76, .32, .52, VELVET if a else PLUM, GOLD, None, 'none')
                chain([(s*.28*(1-i/8), 0, .46+.5*i/8) for s in (-1, 1) for i in range(9)], GOLD, .03)

# 최고급: 크림색 대리석 바닥, 고양이 귀가 솟은 뒷벽, 불 들어오는 벽 간판
def wall():
    ear = lambda x: [(x+.62, 4.5), (x+.1, 5.25), (x-.1, 5.25), (x-.62, 4.5)]
    back_wall(VELVET, GOLD, DEEP, [(4.5, 4.5)]+ear(-.95)+ear(-3.72)+[(-4.5, 4.5)])
    wall_sign(cat_line(2.0, 1.05, .26), GOLD, DEEP, z=3.2)


finish('goyangid', floor=lambda: floor(VELVET, [CREAM], 5, GOLD), wall=wall)
