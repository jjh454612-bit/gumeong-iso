"""사성 (최고급): 하얀 우주 정거장. 커다란 전화기 화면에서 별 넷이 튀어나오고, 행성 받침마다 물건이 하나씩 놓인다."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *

WHITE, PEARL, SILVER = mat('F7F9FB'), mat('E4E9EE'), mat('C3CAD2', METAL)
GOLD, CYAN, SKY, DARK = mat('FFC94A'), mat('9BE4F7', LIT), mat('58B4E8'), mat('49525E')
PALE = mat('BFE9F7')


def star(r, k=.56):
    return smooth([(r*(1 if i % 2 == 0 else k)*cos(pi/2+pi*i/5), r*(1 if i % 2 == 0 else k)*sin(pi/2+pi*i/5)) for i in range(10)], 2)


def band(w, d, r, z, h=.09, k=.02):
    box(w+2*k, d+2*k, h, CYAN, r, .02, z=z, seg=6)


L = 3.2
with counter(-2.25, -.3, 0, L):
    box(COUNTER_D-.05, L-.05, 1.56, WHITE, .58, seg=7)
    band(COUNTER_D-.05, L-.05, .6, .16)
    band(COUNTER_D-.05, L-.05, .6, 1.2)
    box(COUNTER_D+.02, L+.02, .3, SILVER, .6, z=.66, seg=7)
    counter_top(PEARL, r=.6, ret=False, length=L)
    with at(-.1, -.1, COUNTER_H): register('C3CAD2')
    with at(.3, -.98, COUNTER_H): reader('C3CAD2')

# 무대: 별이 튀어나오는 큰 전화기와 궤도 고리
with at(1.75, 1.55):
    t = stage(2.0, WHITE, SILVER, PEARL)
    for k, z in ((2.03, .2), (1.43, .56)): tube([(k*cos(2*pi*i/28), k*sin(2*pi*i/28), z) for i in range(28)], .04, CYAN, 5, True)
    with at(z=t, turn=38), hero():
        with at(0, .15, .05, tilt=-5):
            slab([(x, z+1.75) for x, z in rr(1.95, 3.45, .36, 5)], .34, SILVER, .1)
            slab([(x, z+1.75) for x, z in rr(1.82, 3.32, .32, 5)], .38, WHITE, .04)
            slab([(x, z+1.75) for x, z in rr(1.6, 3.06, .22, 5)], .42, SKY, .02)
            for r, y in ((.72, -.222), (.45, -.232)): slab([(r*cos(2*pi*i/22), 1.8+r*1.25*sin(2*pi*i/22)) for i in range(22)], .02, PALE, .005, y)
        for x, y, z, r, a in ((-.62, -.95, 2.75, .5, 12), (.5, -.75, 2.85, .33, -14), (.42, -1.1, 1.75, .44, 8), (-.66, -.85, 1.4, .4, -10)):
            with at(x, y, z, turn=a*.6, lean=a): slab(star(r), .26, GOLD, .1)
            tube([(x*.35, -.12, 1.8+(z-1.8)*.35), (x*.92, y+.18, z-.02)], [.02, r*.3], PALE, 7)       # 튀어나온 자국
        for a, b, q in ((14, 1.95, 0), (-13, 1.85, 40)):
            with at(0, 0, 1.55, turn=q, tilt=a, lean=a*.4):
                tube([(b*cos(2*pi*i/28), b*sin(2*pi*i/28), 0) for i in range(28)], .05, SILVER, 6, True)
                ball(.15, GOLD, b*cos(.6+q), b*sin(.6+q), 0, 10); ball(.13, SILVER, b*cos(3.6+q), b*sin(3.6+q), 0, 10)


def planet(c, turn=0):
    """고리 두른 행성 받침. 윗면 높이를 돌려준다"""
    disc(.42, .1, SILVER, seg=18); lathe([(.2, .08), (.12, .3), (.2, .44)], SILVER, 14)
    ball(.55, c, 0, 0, .82, 18, .9)
    with at(0, 0, .8, turn=turn, tilt=13): 
        tube([(.8*cos(2*pi*i/26), .8*sin(2*pi*i/26), 0) for i in range(26)], .065, SILVER, 6, True)
        tube([(.8*cos(2*pi*i/26), .8*sin(2*pi*i/26), .07) for i in range(26)], .025, CYAN, 5, True)
    disc(.36, .08, SILVER, z=1.24, seg=18)
    return 1.32


for x, y, c, k in ((.35, -1.35, PALE, 0), (2.0, -2.15, mat('F5D79A'), 1), (3.6, -1.15, mat('D5CDEB'), 2)):
    with at(x, y):
        h = planet(c, 30*k)
        with at(0, 0, h, turn=35):
            if k == 0:       # 노트북
                box(.95, .62, .07, SILVER, .06, .02); box(.76, .32, .02, DARK, .03, .006, y=.07, z=.068)
                with at(0, .29, .06, tilt=-14): box(.95, .06, .64, SILVER, .06, .02); box(.84, .02, .52, SKY, .04, .006, y=-.035, z=.06)
            elif k == 1:     # 태블릿
                with at(tilt=-14): box(.74, .08, .95, WHITE, .1, .025, z=.03); box(.62, .02, .8, SKY, .06, .006, y=-.045, z=.1); slab([(u, v+.52) for u, v in star(.17)], .03, GOLD, .008, -.06)
                box(.5, .3, .06, SILVER, .06, .02, y=.06)
            else:            # 헤드폰
                tube([(.32*cos(pi*i/10), 0, .34+.42*sin(pi*i/10)) for i in range(11)], .07, WHITE, 8)
                for s in (-1, 1):
                    with at(s*.34, 0, .3, lean=90): disc(.21, .16, SKY, z=-.08, e=.04, seg=14)
                tube([(0, .05, 0), (0, .05, .7)], .045, SILVER, 6)
# 초승달처럼 굽은 소파와 탁자
with at(-1.45, -2.45):
    n = 9
    for i in range(n):
        a = radians(178+94*i/(n-1))
        with at(1.35*cos(a), 1.35*sin(a), 0, turn=a*180/pi-90):
            box(.5, .85, .2, SILVER, .05, .03, z=.04); box(.5, .85, .06, CYAN, .05, .015, z=.23)
            box(.5, .85, .3, WHITE, .08, .07, z=.29); box(.6, .3, .95, WHITE, .1, .1, y=.32, z=.36)
    disc(.32, .07, SILVER, seg=16); disc(.08, .66, SILVER, z=.05, seg=10); disc(.56, .1, WHITE, z=.7, seg=24)
    tube([(.55*cos(2*pi*i/24), .55*sin(2*pi*i/24), .75) for i in range(24)], .03, CYAN, 5, True)


def ground():
    floor(SILVER, [WHITE, PEARL], 5, SILVER)
    quads([(WIDE/2, -.1, .09, 8.1), (WIDE/2, -.75, 8.1+WIDE, .09)], CYAN, FLOOR_H+.02)


def porthole(x, z, r):
    with at(x, 4.24, z):
        for q, w, c in ((r, .16, SILVER), (r*.78, .2, PALE)): slab([(q*cos(2*pi*i/24), q*sin(2*pi*i/24)) for i in range(24)], w, c, .03)
        for i in range(8): ball(.04, WHITE, r*.89*cos(pi/4*i), -.09, r*.89*sin(pi/4*i), 4)
        slab([(u-.1, v+.05) for u, v in star(r*.22)], .24, GOLD, .02)


crown = [(4.5, 4.5), (3.9, 4.5), (3.7, 4.95), (1.2, 4.95), (1.0, 4.6), (-.35, 4.6), (-.6, 5.3), (-4.0, 5.3), (-4.2, 4.6), (-4.5, 4.6)]
def wall():
    back_wall(WHITE, SILVER, PEARL, crown)
    wall_sign([(.86, -.5), (1.06, -.3), (1.06, .3), (.86, .5), (-.86, .5), (-1.06, .3), (-1.06, -.3), (-.86, -.5)], SILVER, WHITE)
    porthole(3.2, 2.95, .55); porthole(3.2, 1.4, .45)
    for x in (-.32, 1.15, 2.52): box(.09, .1, 3.3, CYAN, .04, .02, x=x, y=4.25, z=.75)
    box(2.9, .14, 1.45, DARK, .1, .04, x=-2.35, y=4.22, z=.75)       # 벽걸이 텔레비전
    box(2.7, .04, 1.27, SKY, .06, .01, x=-2.35, y=4.14, z=.84)
    for x, z, r in ((-3.0, 1.6, .26), (-1.7, 1.35, .2)):
        with at(x, 4.11, z): slab(star(r), .04, GOLD, .01)


finish('sasung', floor=ground, wall=wall)
