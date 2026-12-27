"""채날 (고급): 검정과 상아색, 진주, 둥근 거울, 사슬끈 덮개 가방. 화풍의 기준이 되는 매장."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *

BLACK, IVORY, GOLD = mat('2B2A2E'), mat('F6EEDD'), mat('D9B566', METAL)
PEARL, GLASS, CREAM = mat('FBF4E6', GLOSS), mat('CFE0E8', GLOSS), mat('EADFC8')
bag = lambda dark, w=.72, h=.46, strap="chain": flap(w, .42, h, BLACK if dark else IVORY, GOLD, strap=strap, quilt=True)

# 계산대
with at(*COUNTER):
    box(COUNTER_D-.02, COUNTER_L-.02, .2, CREAM, .16, .05, seg=4)
    box(COUNTER_D-.12, COUNTER_L-.12, 1.45, BLACK, .14, .05, z=.14, seg=4)
    box(1.4, .9, 1.5, BLACK, .12, .05, x=-1.25, y=COUNTER_L/2-.53, z=.02)
    counter_top(IVORY)
    with at(COUNTER_D/2-.06, 0, .87, turn=90):
        for x in (-1.72, -.57, .57, 1.72):
            frame(.94, .98, .028, GOLD, x=x)
    with at(0, -COUNTER_L/2+.06, .87):
        frame(.86, .98, .028, GOLD)
    with at(-.12, -1.35, COUNTER_H): register('2B2A2E')
    with at(.3, 1.35, COUNTER_H): reader('2B2A2E')
    for i in range(3):      # 계산대 위 진주 그릇
        ball(.09, PEARL, -.12+.12*i, .55+.05*(i % 2), COUNTER_H+.12, 10)
    disc(.3, .06, GOLD, 0, .57, COUNTER_H)


def legs(w, d, h, z=0):
    for x in (-1, 1):
        for y in (-1, 1):
            tube([(x*(w/2-.1), y*(d/2-.1), z), (x*(w/2-.1), y*(d/2-.1), z+h)], [.05, .075], BLACK, 8)
            ball(.06, GOLD, x*(w/2-.1), y*(d/2-.1), z+.06, 8)


def cabinet(w, mirrors):
    d = 1.15
    legs(w, d, .35)
    box(w, d, .75, BLACK, .07, .04, z=.28)
    for s in (-1, 1):
        frame(w/2-.24, .42, .022, GOLD, .05, y=-d/2, z=.65, x=s*w/4)
        ball(.055, GOLD, s*w/4, -d/2-.03, .65, 8)
    legs(w, d, 1.05, 1.0)
    box(w+.06, d+.06, .13, BLACK, .08, .04, z=2.0)
    box(w-.24, d-.24, .03, GLASS, .04, .012, z=2.11)
    tube([(-w/2+.1, -d/2+.1, 2.07), (w/2-.1, -d/2+.1, 2.07)], .02, GOLD, 6)
    for i in range(3):
        with at(-w*.31+i*w*.31, -.1, 1.03): bag(i % 2 == 0, .74, .56, "none")
    if mirrors:
        for x, s in ((-.62, 1.0), (.62, .76)):
            with at(x, .1, 2.13, size=s):
                disc(.24, .07, GOLD)
                tube([(0, 0, .05), (0, 0, .42)], .04, GOLD, 8)
                o = [(.42*cos(2*pi*i/22), .95+.56*sin(2*pi*i/22)) for i in range(22)]
                slab(o, .09, GOLD, .03)
                slab([(a*.86, .95+(b-.95)*.88) for a, b in o], .11, GLASS, .01)
                ball(.06, PEARL, 0, 0, 1.55, 8)
        with at(0, -.2, 2.13): bag(False, .74, .5, "none")
    else:
        for x, k in ((-.6, True), (.55, False)):
            with at(x, -.05, 2.13): bag(k, 1.0, .66)


with at(*BACK_A): cabinet(2.55, True)
with at(*BACK_B): cabinet(2.45, False)

# 계산대 맞은편 유리 탁자: 가방이 계산대 쪽과 바깥쪽을 번갈아 본다
with at(*ISLAND, turn=90):
    w, d = 2.9, 1.25
    legs(w, d, 1.35)
    box(w-.1, d-.1, .1, BLACK, .06, .035, z=.34)
    box(w, d, .13, BLACK, .08, .04, z=1.3)
    box(w-.26, d-.26, .03, GLASS, .04, .012, z=1.41)
    for x, t, k in ((-.85, 0, True), (0, 180, False), (.85, 0, True)):
        with at(x, 0, 1.43, turn=t): bag(k, .86, .62)
    for x, t, k in ((-.7, 180, False), (.7, 180, True)):
        with at(x, 0, .43, turn=t): bag(k, .95, .62, "none")

# 가방 걸이
with at(*SPIN, turn=20):
    box(1.25, 1.25, .16, BLACK, .16, .05)
    tube([(0, 0, .1), (0, 0, 2.5)], .06, BLACK, 10)
    ball(.12, PEARL, 0, 0, 2.6, 12)
    lathe([(.06, .14), (.15, .17), (.15, .24), (.06, .3)], GOLD, 14)
    for a in range(4):
        with at(0, 0, 2.3, turn=90*a):
            tube([(0, 0, 0), (0, -.3, .05), (0, -.55, 0)], .035, BLACK, 6)
            ball(.055, GOLD, 0, -.57, 0, 8)
            low = a % 2
            with at(0, -.5, -1.0-.62*low):
                flap(.8, .34, .56, IVORY if low else BLACK, GOLD, strap='none', quilt=True)
                n = 9
                top = .96+.62*low
                chain([(s*.25*(1-i/n), 0, .38+(top-.38)*i/n) for s in (-1, 1) for i in range(n+1)], GOLD, .03)

outline = smooth([(-.95, -.35), (-.55, -.52), (0, -.6), (.55, -.52), (.95, -.35), (1.03, 0), (.95, .35), (.55, .52), (0, .6), (-.55, .52), (-.95, .35), (-1.03, 0)], 2)
sign(outline, BLACK, IVORY, BLACK)
finish('chanal', floor=lambda: floor(BLACK, [IVORY], 5))
