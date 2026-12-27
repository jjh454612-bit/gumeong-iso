"""에스프레메스 (최고급): 진한 커피색 대리석, 크림색, 구리색. 커피잔 받침 같은 둥근 받침에 가방을 하나씩."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *

COFFEE, CREAM, COPPER = mat('4A2C22', GLOSS), mat('F5E9D6', GLOSS), mat('C67C55', METAL)
VEIN, LATTE, COCOA = mat('8A6450', GLOSS), mat('D9B08C'), mat('5C3426')
IVORY, GOLD = mat('F3E6D0'), mat('E0BC72', METAL)
KIND = ((COCOA, LATTE), (IVORY, COCOA), (LATTE, COCOA))


def item(i, k='tote', s=1):
    a, b = KIND[i % 3]
    with at(size=s):
        if k == 'tote': tote(.92, .48, .68, a, a, GOLD, b)
        else: flap(.98, .42, .62, a, GOLD, a, 'loop' if k == 'loop' else 'none')


def saucer(r, z, x=0, y=0):
    """커피잔 받침: 구리 테를 두른 크림색 대리석"""
    lathe([(r*.55, z), (r*.86, z+.05), (r, z+.1), (r+.03, z+.14), (r, z+.18), (r*.9, z+.19)], COPPER, 28, x, y)
    disc(r*.92, .06, CREAM, x, y, z+.15, .02, 28)
    return z+.21


def column(r, h, n=16):
    """세로 골이 진 구리 기둥"""
    disc(r*1.12, .12, COPPER, e=.04)
    disc(r*.9, h, COFFEE, z=.08, e=.02)
    for i in range(n):
        a = 2*pi*i/n
        tube([(r*.93*cos(a), r*.93*sin(a), .1), (r*.93*cos(a), r*.93*sin(a), h+.04)], r*.13, COPPER, 6)


def veins(lines, r=.014):
    for l in lines: tube(l, r, VEIN, 4)


L = 3.2
with counter(-2.2, 1.0, 0, L):
    # 양 끝이 둥근 곡선 계산대
    r = COUNTER_D/2-.02
    for w, d, z0, h, c in ((COUNTER_D-.02, L-.02, 0, .2, COPPER), (COUNTER_D-.14, L-.14, .14, 1.45, COFFEE)):
        box(w, d, h, c, r-.08, .05, z=z0, seg=7)
    box(1.4, .9, 1.5, COFFEE, .4, .05, x=-1.25, y=L/2-.53, z=.02, seg=6)
    box(COUNTER_D+.12, L+.12, .07, COPPER, r, .03, z=COUNTER_H-.22, seg=7)
    counter_top(CREAM, r=.68, length=L)
    f = COUNTER_D/2-.066
    veins([[(f, -1.04, .3), (f, -0.81, .7), (f, -0.85, 1.0), (f, -0.52, 1.4)], [(f, -0.81, .7), (f, -0.45, .62), (f, -0.26, .35)],
           [(f, 0.07, 1.4), (f, 0.26, 1.0), (f, 0.62, .85), (f, 0.81, .4)], [(f, 0.26, 1.0), (f, 0.20, .6), (f, 0.33, .3)], [(f, 0.72, 1.42), (f, 0.91, 1.1), (f, 1.05, 1.05)]])
    with at(-.12, -.8, COUNTER_H): register('3B2620')
    with at(.3, .95, COUNTER_H): reader('B06C48')
    with at(.05, .15, COUNTER_H):     # 커피잔 한 벌
        t = saucer(.3, 0)
        lathe([(.1, t), (.17, t+.05), (.22, t+.17), (.23, t+.25), (.19, t+.25), (.17, t+.2)], CREAM, 18)
        disc(.18, .03, COFFEE, z=t+.18, e=.008, seg=18)
        tube([(.21, 0, t+.2), (.32, 0, t+.2), (.33, 0, t+.1), (.2, 0, t+.08)], .025, COPPER, 6)

# 무대: 커피잔 받침 위에 대표 가방 하나를 크게
with at(1.75, 2.05, 0):
    t = stage(2.05, COCOA, COPPER, CREAM)
    with at(0, 0, t):
        column(.62, .34)
        t2 = saucer(1.12, .4)
        with at(0, 0, t2, turn=32): item(0, s=1.95)
# 무대 옆 골진 기둥 하나
with at(3.75, -.35, 0):
    column(.5, 1.0)
    t = saucer(.74, 1.07)
    with at(0, 0, t, turn=35): item(2, 'loop')
# 앞쪽 모서리: 두 층 받침
with at(3.4, -3.3, 0):
    disc(.5, .12, COPPER, e=.04)
    tube([(0, 0, .1), (0, 0, .85)], .09, COPPER, 10)
    t = saucer(.92, .8)
    tube([(0, 0, t-.05), (0, 0, 1.85)], .06, COPPER, 10)
    with at(-.42, .12, t, turn=-90): item(0, 'flap', .82)
    with at(.42, -.1, t, turn=90): item(1, 'flap', .82)
    t = saucer(.66, 1.8)
    with at(0, 0, t, turn=20): item(1, s=.92)
# 손님 자리: 소파와 커피 한 잔
with at(-3.55, -2.95, 0, turn=90): sofa(2.6, LATTE, COPPER, IVORY)
with at(-1.75, -2.95, 0):
    t = tea_table(.62, .72, CREAM, COPPER)
    with at(.05, -.1, t):
        k = saucer(.24, 0)
        lathe([(.08, k), (.14, k+.04), (.18, k+.14), (.19, k+.2), (.155, k+.2), (.14, k+.16)], CREAM, 16)
        disc(.145, .025, COFFEE, z=k+.145, e=.008, seg=16)

# 최고급: 진한 대리석 바닥, 뒷벽, 불 들어오는 벽 간판
def wall():
    back_wall(COCOA, COPPER, mat('6E4634'), [(4.5, 4.5)]+[(-2.35+1.95*cos(pi*i/12), 4.5+.7*sin(pi*i/12)) for i in range(13)]+[(-4.5, 4.5)])
    wall_sign([(1.0*cos(2*pi*i/28), .6*sin(2*pi*i/28)) for i in range(28)], COPPER, IVORY)


finish('espre', floor=lambda: floor(CREAM, [COFFEE], 5, COPPER), wall=wall)
