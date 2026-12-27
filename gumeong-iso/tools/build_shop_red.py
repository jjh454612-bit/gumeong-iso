"""레드바틀 (최고급): 하얗고 깨끗한 실험실 카페. 커다란 빨간 병이 주인공이고, 벽 선반에 빨간 병이 줄지어 선다."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_cafe import *

RED, DEEP, WHITE, GOLD = mat('D8353B', GLOSS), mat('A92028'), mat('FBFAF6'), mat('DDB26A', METAL)
PALE, GLASSY = mat('ECE8E0'), mat('DDEDF2', GLOSS)


def bottle(s, seg=12, cap=None):
    """어깨가 둥근 병. s 는 높이"""
    lathe([(s*.24, 0), (s*.28, s*.03), (s*.29, s*.1), (s*.29, s*.5), (s*.25, s*.62), (s*.13, s*.7), (s*.11, s*.75), (s*.11, s*.86), (s*.145, s*.87), (s*.145, s*.93), (.01, s*.93)], RED, seg)
    if cap is not None: lathe([(s*.09, s*.92), (s*.13, s*.95), (s*.13, s*1.02), (.01, s*1.04)], cap, seg)


def flask(s, juice):
    """둥근 바닥 실험 병 (불투명한 유리색에 커피가 비친 두 색)"""
    ball(s*.4, juice, 0, 0, s*.42, 14)
    lathe([(s*.33, s*.62), (s*.15, s*.8), (s*.12, s*1.05), (s*.17, s*1.1), (.01, s*1.08)], GLASSY, 14)


# 계산대는 앞 왼쪽, 길게 이어진 실험대는 뒤쪽 벽을 따라
L = 3.0
with counter(-2.15, -.75, 0, L):
    box(COUNTER_D, L, 1.56, WHITE, .14)
    box(COUNTER_D+.03, L+.03, .12, GOLD, .16)
    box(COUNTER_D+.03, L+.03, .3, RED, .16, z=.72)
    counter_top(PALE, r=.18, ret=False, length=L)
    with at(-.1, -.55, COUNTER_H): register('D8353B')
    with at(.32, .28, COUNTER_H): reader('DDB26A')
    with at(0, 1.02, COUNTER_H):
        disc(.34, .06, GOLD, seg=16)
        with at(z=.05): bottle(.85, 14, GOLD)

# 무대: 커다란 빨간 병과 구리관
with at(1.7, 1.3):
    t = stage(2.05, WHITE, GOLD, PALE)
    with at(z=t, turn=38), hero():
        bottle(3.3, 32)
        lathe([(.3, 3.0), (.42, 3.06), (.42, 3.36), (.01, 3.46)], GOLD, 24)
        slab([(u, v+1.05) for u, v in rr(.9, .8, .2, 4)], .08, WHITE, .02, -.97)
        for s in (-1, 1):
            with at(s*1.32, -.1): 
                tube([(.2*cos(2*pi*i/12), .2*sin(2*pi*i/12), .5) for i in range(12)], .03, GOLD, 6, True)
                for k in range(3): tube([(.2*cos(2.1*k), .2*sin(2.1*k), .5), (.27*cos(2.1*k), .27*sin(2.1*k), 0)], .025, GOLD, 5)
                with at(z=.42): flask(.85, COFFEE if s > 0 else RED)
            tube(flow([(s*.36, 0, 2.95), (s*.95, -.05, 3.0), (s*1.32, -.1, 2.5), (s*1.32, -.1, 1.3)], 4), .05, GOLD, 8)
# 핸드드립 받침이 줄지은 긴 탁자 (가운데 앞, 손님이 둘러서는 곳)
with at(.75, -2.85):
    box(3.4, 1.15, .12, WHITE, .1, .05, z=.92)
    for x in (-1.45, 1.45): box(.16, .95, .94, GOLD, .05, .02, x=x)
    for i in range(3):
        with at(-1.05+i*1.05, 0, 1.03):
            box(.62, .5, .06, GOLD, .06, .02)
            for s in (-1, 1): tube([(s*.25, .15, .03), (s*.25, .15, .78)], .025, GOLD, 5)
            tube([(.2*cos(2*pi*k/12), .02+.2*sin(2*pi*k/12), .76) for k in range(12)], .028, GOLD, 5, True)
            for s in (-1, 1): tube([(s*.25, .15, .76), (s*.17, .1, .76)], .025, GOLD, 5)
            lathe([(.03, .5), (.24, .84), (.21, .84), (.01, .62)], WHITE, 12, 0, .02)
            lathe([(.01, .72), (.17, .78), (.01, .8)], COFFEE, 12, 0, .02)
            lathe([(.13, .05), (.17, .1), (.14, .32), (.11, .38), (.01, .36)], (COFFEE, RED, COFFEE)[i], 12, 0, .02)
for x, y in ((-.2, -4.0), (1.0, -4.0), (2.1, -4.0)):
    with at(x, y):
        disc(.3, .06, GOLD, seg=14); disc(.05, .6, GOLD, z=.04, seg=8); disc(.35, .16, RED, z=.6, e=.06, seg=16)
with at(-3.55, -3.35, 0, turn=90): sofa(1.9, WHITE, GOLD, RED)


def wall():
    back_wall(WHITE, GOLD, PALE, [(4.5, 4.5), (3.0, 4.5), (2.9, 4.9), (-.2, 4.9), (-.3, 4.5), (-.7, 4.5), (-.8, 5.2), (-3.9, 5.2), (-4.0, 4.5), (-4.5, 4.5)], lamps=(1.15, 2.5))
    wall_sign(rr(2.05, 1.1, .5, 6), RED, WHITE)
    for x, w in ((.45, 1.1), (3.2, 1.0)):       # 벽 선반의 작은 병들
        for z in (1.05, 2.15, 3.2):
            box(w, .42, .07, GOLD, .03, .02, x=x, y=4.1, z=z)
            for k in (-.3, 0, .3):
                with at(x+k*w, 4.08, z+.07): bottle(.68, 10)


finish('red', floor=lambda: floor(PALE, [WHITE, mat('F1EEE8')], 5, GOLD), wall=wall)
