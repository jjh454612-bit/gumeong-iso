"""햄버거집 (보통): 계산대도 의자도 전부 먹는 것. 커다란 햄버거가 계산대 옆에 서 있다."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_cafe import *

BUN, SEED, LEAF, PATTY = mat('E9A24A'), mat('FFF0C9'), mat('7DBB4C'), mat('7A4327')
CHEESE, TOMATO, FRY, RED, CREAMY = mat('FFC83D'), mat('E2503E'), mat('FFD45E'), mat('D94A3D'), mat('FFF3DC')


def burger(s, seg=14, seeds=0):
    """s 는 반지름"""
    def ring(r, z, h, c, wave=0, n=None):
        n = n or seg
        rows = [[((r*k+wave*sin(5*2*pi*i/n))*cos(2*pi*i/n)*s, (r*k+wave*sin(5*2*pi*i/n))*sin(2*pi*i/n)*s, (z+h*t+wave*.7*cos(5*2*pi*i/n))*s) for i in range(n)] for k, t in ((.9, 0), (1, .25), (1, .75), (.9, 1))]
        skin(rows, c)
    lathe([(s*.86, 0), (s*.97, s*.08), (s*1.0, s*.22), (s*.96, s*.32), (.01, s*.33)], BUN, seg)
    ring(1.05, .32, .1, LEAF, .06, max(seg, 20))
    ring(1.0, .42, .26, PATTY)
    with at(0, 0, .66*s, turn=20): skin([[(x*s, y*s, z*s) for x, y in ((1.12, 0), (.72, .72), (0, 1.12), (-.72, .72), (-1.12, 0), (-.72, -.72), (0, -1.12), (.72, -.72))] for z in (.0, .07)], CHEESE)
    ring(.95, .74, .13, TOMATO)
    ring(1.05, .87, .09, LEAF, .06, max(seg, 20))
    lathe([(s*.98, s*.98), (s*1.03, s*1.06), (s*.98, s*1.26), (s*.78, s*1.5), (s*.45, s*1.65), (.01, s*1.7)], BUN, seg)
    for i in range(seeds):
        a, t = 2.4*i, .18+.62*(i/seeds)**.6
        r = s*.98*t
        ball(s*.05, SEED, r*cos(a), r*sin(a), s*(1.72-.62*t*t), 6, .7)


def fries(w=.62):
    """감자튀김 의자: 튀김이 등받이. 앞면 -y"""
    box(w, .55, .5, RED, .08, .05, z=.02)
    box(w+.02, .6, .1, CHEESE, .1, .04, z=.48)
    box(w, .16, .75, RED, .07, .05, y=.26, z=.35)
    for i in range(5):
        with at(-w/2+w*(i+.5)/5, .26+.05*(-1)**i, .95, lean=(i-2)*4): box(.11, .11, .52+.12*(i*7 % 3), FRY, .02, .015, z=-.05, seg=1)


def drink(s):
    with at(size=s):
        lathe([(.16, 0), (.21, .48), (.23, .5), (.23, .56), (.01, .58)], RED, 12)
        lathe([(.185, .16), (.193, .16), (.208, .34), (.2, .34)], CREAMY, 12)
        tube([(.03, 0, .55), (.06, 0, .82), (.16, 0, .88)], .025, CREAMY, 5)


# 햄버거를 길게 늘인 계산대
L = 3.4
with counter(-1.9, -.9, 0, L):
    for z, h, c, k in ((0, .42, BUN, 0), (.4, .16, LEAF, .1), (.54, .4, PATTY, .02), (.92, .13, CHEESE, .1), (1.03, .2, TOMATO, .0), (1.2, .13, LEAF, .1), (1.31, .24, BUN, .03)):
        box(COUNTER_D+k, L+k, h, c, .5, .06, z=z, seg=6)
    counter_top(BUN, r=.54, ret=False, length=L)
    with at(-.1, -.6, COUNTER_H): register('D94A3D')
    with at(.32, .28, COUNTER_H): reader('FFC83D')
    for x, y, c in ((.2, -1.3, RED), (-.12, -1.38, CHEESE)):      # 양념 병
        with at(x, y, COUNTER_H): lathe([(.13, 0), (.14, .04), (.14, .36), (.05, .46), (.02, .62), (.01, .62)], c, 12)
    with at(.05, 1.1, COUNTER_H):
        box(.62, .8, .06, CREAMY, .06, .02)
        with at(0, .17, .06): burger(.2, 12)
        with at(.02, -.22, .06): drink(.75)
# 거대한 햄버거
with at(.35, 2.75):
    disc(1.62, .14, CREAMY, e=.05, seg=30)
    with at(z=.13): burger(1.42, 34, 26)
# 탁자 둘과 감자튀김 의자
for x, y, t in ((2.75, -.55, 15), (.7, -3.2, 5)):
    with at(x, y, 0, turn=t):
        h = round_table(.68, CHEESE, RED, .95)
        with at(-.22, .1, h): burger(.2, 12)
        with at(.26, -.12, h): drink(.7)
        for s in (90, 270):
            with at(turn=s):
                with at(0, 1.12): fries(.72)
# 음료 기계
with at(3.45, 3.55):
    box(1.15, .95, .95, CREAMY, .1, .05)
    box(1.2, 1.0, .1, RED, .12, .03, z=.9)
    box(1.1, .7, 1.0, RED, .12, .06, y=.1, z=1.0)
    for i, c in enumerate((CHEESE, LEAF, TOMATO)):
        with at(-.32+.32*i, -.27, 1.62): ball(.1, c, 0, 0, 0, 8)
        tube([(-.32+.32*i, -.3, 1.5), (-.32+.32*i, -.34, 1.38)], .035, STEEL, 6)
    with at(.1, -.32, 1.0): drink(.6)
bun = [(1.05, -.5), (1.1, -.2), (1.06, .05), (.95, .35), (.62, .6), (0, .7), (-.62, .6), (-.95, .35), (-1.06, .05), (-1.1, -.2), (-1.05, -.5)]
sign(smooth(bun, 3), BUN, CREAMY, RED)
finish('burger')
