"""세잎클로버 (최고급): 온실 정원. 커다란 세잎클로버가 자라는 무대와 유리 덮개 대신 금빛 새장에 든 보석."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *

DARK, LEAF, FRESH = mat('1F5A41'), mat('4C9A57'), mat('7DBB66')
IVORY, GOLD, GEM = mat('F5EBD8'), mat('DDB65C', METAL), mat('2FA574', GLOSS)


def trefoil(r, n=2):
    """세 잎 윤곽 (가운데 0,0). 잎마다 끝이 살짝 파인 하트"""
    out = []
    for k in range(3):
        a0 = pi/2+2*pi*k/3
        for da, q in ((-.98, .24), (-.72, .74), (-.38, 1.0), (0, .86), (.38, 1.0), (.72, .74)):
            out.append((r*q*cos(a0+da), r*q*sin(a0+da)))
    return smooth(out, n)


def clover(r, color, tilt=-62, turn=0):
    """줄기 끝에 달린 세 잎. 살짝 위를 본다"""
    with at(turn=turn, tilt=tilt):
        slab(trefoil(r), r*.2, color, r*.07)
        for k in range(3):
            a = pi/2+2*pi*k/3
            tube([(0, -r*.1, 0), (r*.7*cos(a), -r*.115, r*.7*sin(a))], r*.03, FRESH if color == LEAF else LEAF, 5)


def cage(r, h):
    """금빛 새장. 윗면에 놓는다"""
    tube([(r*cos(2*pi*i/18), r*sin(2*pi*i/18), .03) for i in range(18)], .035, GOLD, 5, True)
    for i in range(6):
        a = 2*pi*i/6
        tube([(r*cos(a), r*sin(a), 0), (r*cos(a), r*sin(a), h*.55), (r*.82*cos(a), r*.82*sin(a), h*.82), (.02*cos(a), .02*sin(a), h)], .022, GOLD, 5)
    ball(.06, GOLD, 0, 0, h+.05, 8)


def ring(c):
    tube([(.2*cos(2*pi*i/18), 0, .24+.2*sin(2*pi*i/18)) for i in range(18)], .045, GOLD, 7, True)
    with at(0, 0, .52): 
        with at(tilt=-25): slab(trefoil(.2, 2), .08, c, .02)


def pot(x, y, s, stems):
    with at(x, y, 0, size=s):
        lathe([(.4, 0), (.46, .05), (.56, .62), (.62, .64), (.62, .8), (.52, .8), (.5, .72), (.01, .72)], IVORY, 22)
        lathe([(.555, .44), (.57, .46), (.585, .54), (.565, .55)], GOLD, 22)
        for dx, dy, h, r, c, t in stems:
            tube(flow([(0, 0, .7), (dx*.4, dy*.4, .7+h*.55), (dx, dy, .7+h)]), .045, FRESH, 6)
            with at(dx, dy, .7+h): clover(r, c, turn=t)


L = 3.2
with counter(-2.2, -.2, 0, L):
    box(COUNTER_D-.05, L-.05, 1.56, DARK, .5, seg=7)
    box(1.4, .9, 1.54, DARK, .3, x=-1.25, y=L/2-.53, seg=5)
    for z in (0, 1.42): box(COUNTER_D+.04, L+.04, .13, GOLD, .53, z=z, seg=7)
    with at(COUNTER_D/2+.0, 0, .8, turn=90):
        for x in (-.85, 0, .85): slab([(x+p, q) for p, q in trefoil(.36, 2)], .1, LEAF if x else FRESH, .025)
    counter_top(IVORY, r=.54, length=L)
    with at(-.12, -.85, COUNTER_H): register('2B6B4E')
    with at(.3, .95, COUNTER_H): reader('DDB65C')

# 무대: 커다란 세잎클로버 한 송이와 이슬 같은 보석
with at(1.6, 1.75):
    t = stage(2.0, DARK, GOLD, IVORY)
    with at(z=t, turn=38), hero():
        disc(.62, .3, IVORY, e=.08, seg=26)
        disc(.66, .08, GOLD, z=.2, e=.03, seg=26)
        tube(flow([(0, 0, .28), (.12, 0, .9), (-.05, .02, 1.5), (0, .05, 2.0)], 5), .1, FRESH, 9)
        with at(0, 0, 2.45, tilt=-14):
            slab(trefoil(1.12, 5), .26, LEAF, .09)
            for k in range(3):
                a = pi/2+2*pi*k/3
                tube([(0, -.14, 0), (.78*cos(a), -.15, .78*sin(a))], .035, FRESH, 6)
            ball(.24, GEM, 0, -.17, 0, 14)
            tube([(.25*cos(2*pi*i/16), -.15, .25*sin(2*pi*i/16)) for i in range(16)], .045, GOLD, 6, True)
        for x, y, h, r, t2 in ((.62, -.1, .75, .36, 10), (-.6, .05, .95, .4, -15)):
            tube(flow([(0, 0, .25), (x*.6, y, h*.7), (x, y, h)]), .05, FRESH, 6)
            with at(x, y, h): clover(r, FRESH, -48, t2)

# 화분과 새장
pot(3.85, 3.75, 1.0, ((-.3, -.1, 1.5, .4, LEAF, 30), (.28, .05, 1.1, .32, FRESH, 60), (.05, -.3, .7, .28, LEAF, 10)))
pot(-1.6, 3.7, .9, ((-.2, -.1, 1.0, .36, FRESH, 30), (.3, 0, .7, .3, LEAF, 50)))
with at(3.35, -3.1, turn=35):
    box(2.0, 1.15, .82, DARK, .45, seg=7)
    for z in (0, .72): box(2.06, 1.21, .12, GOLD, .48, z=z, seg=7)
    box(2.0, 1.15, .07, IVORY, .45, z=.82, seg=7)
    for s, c in ((-1, GEM), (1, LEAF)):
        with at(s*.48, 0, .88):
            cage(.38, 1.0)
            ring(c)
pot(1.2, -3.75, .85, ((-.25, -.05, .8, .34, LEAF, 20), (.25, .1, 1.1, .36, FRESH, 50)))
# 손님 자리: 정원 벤치 같은 소파
with at(-3.55, -3.2, 0, turn=90): sofa(2.3, LEAF, GOLD, IVORY)
with at(-1.8, -3.25):
    t = tea_table(.6, .7, IVORY, GOLD)
    with at(z=t, size=.9): ring(GEM)

hills = [(4.5, 4.5)]+[(3.0+1.15*cos(pi*i/8), 4.5+.45*sin(pi*i/8)) for i in range(1, 8)]+[(.75+1.05*cos(pi*i/8), 4.5+.4*sin(pi*i/8)) for i in range(1, 8)]+[(-2.35+1.95*cos(pi*i/12), 4.5+.85*sin(pi*i/12)) for i in range(1, 12)]+[(-4.5, 4.5)]
def wall():
    back_wall(DARK, GOLD, mat('2C6E50'), hills)
    wall_sign([(1.02*cos(2*pi*i/28), .55*sin(2*pi*i/28)) for i in range(28)], GOLD, IVORY, z=3.15)
    with at(-2.35, 4.12, 4.68): slab(trefoil(.55, 4), .16, FRESH, .04)


finish('clover', floor=lambda: floor(IVORY, [DARK, mat('2C6E50')], 5, GOLD), wall=wall)
