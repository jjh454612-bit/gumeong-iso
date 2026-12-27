"""망고 (최고급): 반으로 자른 커다란 망고 속이 전자제품 진열장. 망고나무와 잎사귀 탁자."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *

SKIN, FLESH, HOLLOW, LEAF = mat('F59A3C'), mat('FFCF4A'), mat('F2B02E'), mat('5FA84F')
WHITE, IVORY, GOLD, STEM = mat('FFFDF6'), mat('FFF3D2'), mat('E0B252', METAL), mat('8A5A34')
DARK, SCREEN, SILVER = mat('4A4A50'), mat('A9E0EE'), mat('C9CDD2', METAL)


def laptop(s, body=SILVER):
    with at(size=s):
        box(1.0, .7, .07, body, .06, .02)
        box(.8, .36, .02, DARK, .03, .006, y=.08, z=.068)
        with at(0, .33, .06, tilt=-14):
            box(1.0, .06, .68, body, .06, .02)
            box(.9, .02, .56, SCREEN, .04, .006, y=-.035, z=.06)
            for i, w in enumerate((.5, .34)): box(w, .02, .07, WHITE, .02, .005, x=-.12, y=-.048, z=.4-.14*i, seg=1)


def phone(s, body=FLESH):
    with at(size=s, tilt=-12):
        box(.42, .08, .8, body, .09, .025, z=.04)
        box(.36, .02, .7, SCREEN, .07, .006, y=-.045, z=.09)
        for x in (-.09, .09):
            for z in (.55, .38): box(.11, .015, .11, WHITE, .025, .004, x=x, y=-.056, z=z, seg=1)
    box(.4*s, .25*s, .05, GOLD, .05, .02, y=.03)


def leaf(l, w, t=.05):
    """누운 잎. +x 로 뻗는다"""
    slab(smooth([(0, 0), (l*.3, w*.5), (l*.7, w*.42), (l, 0), (l*.7, -w*.42), (l*.3, -w*.5)], 3), t, LEAF, .015)


def fruit(r):
    lathe([(r*sin(pi*i/8)*(1+.12*cos(pi*i/8)), -r*1.2*cos(pi*i/8)) for i in range(9)], SKIN if r > .2 else FLESH, 12)
    tube([(0, 0, r*1.1), (0, 0, r*1.45)], r*.13, STEM, 5)


# 계산대는 뒤쪽 오른편, 간판 밑
L = 3.1
with counter(2.0, 2.25, -90, L):
    box(COUNTER_D-.04, L-.04, 1.56, WHITE, .4, seg=6)
    for z in (0, 1.42): box(COUNTER_D+.04, L+.04, .13, GOLD, .43, z=z, seg=6)
    with at(COUNTER_D/2, 0, .8, turn=90):
        for i in range(5):
            with at(-.96+.48*i, 0, 0):
                slab(smooth([(-.17, -.1), (-.1, .2), (.12, .22), (.2, -.02), (.06, -.24)], 3), .09, (FLESH, SKIN)[i % 2], .02)
                with at(.05, -.02, .24, lean=-25): leaf(.2, .13, .06)
    counter_top(FLESH, r=.44, ret=False, length=L)
    with at(-.1, -.1, COUNTER_H): register('F59A3C')
    with at(.3, .85, COUNTER_H): reader('E0B252')

# 무대: 반 자른 망고 진열장
def half(k):
    """길쭉하고 한쪽 끝이 부리처럼 휜 망고 옆모습. 비스듬히 서 있다"""
    a = radians(-20)
    p = [(-.2, 1.95), (-.85, 1.6), (-1.25, .8), (-1.3, -.2), (-1.02, -1.15), (-.42, -1.85), (.35, -2.12), (.95, -1.95), (1.02, -1.55), (1.08, -.95), (1.22, -.1), (1.12, .85), (.62, 1.65)]
    return smooth([(k*(x*cos(a)-z*sin(a)), k*(x*sin(a)+z*cos(a))) for x, z in p], 3)
with at(-2.0, 1.35):
    t = stage(2.0, WHITE, GOLD, IVORY)
    with at(z=t, turn=38), hero():
        with at(0, .1, 2.02):
            slab(half(1.08), .8, mat('E8683F'), .36, .38)
            slab(half(1.1), .6, SKIN, .2, -.18)
            slab(half(.97), .16, FLESH, .05, -.55)
            slab(half(.74), .12, HOLLOW, .03, -.62)
            for x, z, w in ((-.15, -.95, 1.75), (.12, .1, 1.75)): box(w, .95, .1, WHITE, .12, .03, x=x, y=-.95, z=z)
            with at(-.42, -1.05, -.85): laptop(.82)
            with at(.42, -1.05, -.85, turn=-8): phone(.9, WHITE)
            with at(.42, -1.05, .2): laptop(.82, FLESH)
            with at(-.42, -1.05, .2, turn=8): phone(.9)
            tube([(.48, .1, 1.85), (.56, .1, 2.15), (.74, .1, 2.32)], .1, STEM, 8)
            with at(.58, .05, 2.1, lean=-10): leaf(1.15, .56, .1)
        for x, y, r in ((1.42, -.75, .3), (-1.45, -.7, .27)):
            with at(x, y, r*1.1, lean=12): fruit(r)

# 나무 진열대 셋: 높이가 다르게 엇갈려 있다
for x, y, h, c in ((1.15, -1.45, 1.0, 0), (2.75, -2.1, .75, 1), (1.35, -3.3, .6, 2)):
    with at(x, y):
        disc(.72, h-.08, WHITE if c != 1 else FLESH, e=.08, seg=24)
        disc(.78, .1, GOLD, z=h-.1, e=.03, seg=24)
        with at(0, 0, h, turn=35):
            if c == 0: laptop(1.0)
            elif c == 1:
                with at(-.25, 0): phone(1.15, SKIN)
                with at(.28, .02): phone(1.15, WHITE)
            else:
                tube([(.32*cos(pi*i/10), 0, .32+.42*sin(pi*i/10)) for i in range(11)], .07, FLESH, 8)      # 헤드폰
                for s in (-1, 1):
                    with at(s*.34, 0, .28, lean=90): disc(.2, .15, WHITE, z=-.075, e=.04, seg=14)
                box(.3, .3, .06, GOLD, .08, .02); tube([(0, .05, 0), (0, .05, .68)], .04, GOLD, 6)
# 망고나무
with at(-3.65, -1.75):
    lathe([(.42, 0), (.5, .06), (.6, .62), (.5, .64), (.01, .58)], WHITE, 20)
    tube([(.585*cos(2*pi*i/20), .585*sin(2*pi*i/20), .5) for i in range(20)], .045, GOLD, 6, True)
    tube(flow([(0, 0, .5), (.08, 0, 1.2), (-.04, 0, 1.8)], 3), .11, STEM, 8)
    for x, y, z, r in ((0, 0, 2.3, .62), (.4, -.2, 2.05, .42), (-.35, -.15, 2.05, .4), (.05, .3, 2.1, .42)): ball(r, LEAF, x, y, z, 12, .85)
    for x, y, z in ((.45, -.55, 1.85), (-.2, -.6, 2.05), (.62, .05, 2.2), (.1, -.5, 2.6)):
        with at(x, y, z): fruit(.18)
# 손님 자리와 잎사귀 탁자
with at(-2.35, -3.6, 0, turn=180): sofa(2.4, FLESH, GOLD, WHITE)
with at(-1.95, -2.2):
    disc(.3, .07, GOLD, seg=14); disc(.07, .62, GOLD, z=.05, seg=8)
    with at(-.75, 0, .68, tilt=90): leaf(1.5, 1.35, .1)
    tube([(-.6, 0, .74), (.6, 0, .74)], .03, mat('8CC979'), 5)

hill = [(4.5, 4.5)]+[(2.0+2.2*cos(pi*i/14), 4.5+.85*sin(pi*i/14)) for i in range(1, 14)]+[(-.2, 4.5), (-4.5, 4.5)]
def wall():
    back_wall(WHITE, GOLD, IVORY, hill, lamps=(-1.6, -3.2))
    wall_sign([(1.02*cos(2*pi*i/28), .55*sin(2*pi*i/28)) for i in range(28)], SKIN, IVORY, x=2.0, z=3.62)
    for x, z, a in ((-4.05, 3.75, 25), (-3.3, 3.95, 150), (-.6, 4.2, 200), (-.1, 4.1, -20), (3.9, 2.4, 100), (.1, 2.5, 75)):
        with at(x, 4.2, z, lean=-a): leaf(.7, .34, .07)
    for x, z in ((-3.75, 3.3), (-.35, 3.7), (3.85, 2.2), (.25, 2.25)):
        with at(x, 4.12, z): fruit(.2)


finish('mango', floor=lambda: floor(FLESH, [WHITE, IVORY], 5, GOLD), wall=wall)
