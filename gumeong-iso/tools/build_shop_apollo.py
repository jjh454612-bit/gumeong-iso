"""아폴로 (고급): 로켓 발사장. 두 로켓 사이에 옷을 걸고, 가운데 달 바위에 우주복 같은 옷을 세운다."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_wear import *

NAVY, SILVER, ORANGE = mat('2F4672'), mat('CED4DB', (.36, .2)), mat('EE8B45')
WHITE, MOON, SHADE = mat('F6F4EE'), mat('C3C5C6'), mat('A2A6AA')
WINDOW = mat('8FCDE6', GLOSS)
C = ((ORANGE, NAVY), (NAVY, ORANGE), (WHITE, ORANGE))
wear = lambda i, **q: (lambda: jacket(*C[i % 3], buttons=None, puffy=True, **q))


def rocket(h, r=.5):
    """세워 둔 로켓. 밑면이 바닥"""
    lathe([(r*.42, .3), (r*.62, .1), (r*.7, .12), (r*.55, .42)], SHADE, 18)
    lathe([(r*.6, .38), (r*.86, .6), (r, h*.36), (r*.98, h*.55), (r*.8, h*.74)], SILVER, 24)
    lathe([(r*.82, h*.735), (r*.84, h*.76), (r*.66, h*.86), (r*.34, h*.95), (.03, h)], ORANGE, 24)
    lathe([(r*.9, h*.19), (r*.985, h*.2), (r*.99, h*.235), (r*.92, h*.245)], ORANGE, 24)
    for i in range(4):
        with at(turn=90*i+45):
            slab([(r*.75, .5), (r*1.55, 0), (r*1.62, .45), (r*1.3, h*.26), (r*.9, h*.36)], .13, ORANGE, .04)
    with at(0, -r*.97, h*.56, tilt=90):
        disc(r*.42, .1, NAVY, z=-.02, seg=18)
        disc(r*.3, .1, WINDOW, z=.01, seg=18)


def crater(r, x, y, z):
    tube([(x+r*cos(2*pi*i/14), y+r*sin(2*pi*i/14), z) for i in range(14)], .05, SHADE, 5, True)


L = 3.4
with counter(-2.15, -.95, 12, L):
    staff(-1.36, .1)
    box(COUNTER_D, L, 1.56, NAVY, .38, seg=6)
    for z in (0, 1.42): box(COUNTER_D+.06, L+.06, .14, SILVER, .41, z=z, seg=6)
    with at(COUNTER_D/2+.02, 0, .8, turn=90, lean=90):       # 앞면의 작은 로켓
        lathe([(.06, -.62), (.2, -.5), (.24, -.1), (.17, .25)], SILVER, 12)
        lathe([(.175, .24), (.1, .45), (.02, .6)], ORANGE, 12)
        for s in (-1, 1): slab([(s*.18, -.5), (s*.42, -.72), (s*.42, -.45), (s*.2, -.15)][::s], .1, ORANGE, .02)
    for y in (-1.3, 1.3):
        for z in (.4, 1.15): ball(.045, SILVER, COUNTER_D/2+.0, y, z, 6)
    counter_top(SILVER, r=.42, ret=False, length=L)
    with at(-.1, -.95, COUNTER_H): register('2F4672')
    with at(.25, .95, COUNTER_H): reader('EE8B45')

# 뒤쪽: 로켓 둘 사이의 옷걸이
with at(1.55, 3.45):
    for s in (-1, 1):
        with at(s*2.05, 0): rocket(4.3, .58)
    rail(3.2, 2.7, SILVER, [wear(i) for i in range(5)], feet=False)
# 가운데: 달 바위 두 단
with at(1.6, -.6):
    lathe([(1.62, 0), (1.75, .12), (1.72, .5), (1.6, .62), (.01, .62)], MOON, 30)
    lathe([(.86, .6), (.92, .7), (.88, 1.12), (.78, 1.2), (.01, 1.2)], MOON, 24)
    for a in (15, 80, 150, 215, 285, 335):
        with at(1.72*cos(radians(a)), 1.72*sin(radians(a)), .32, turn=a+90, tilt=90): crater(.13, 0, 0, .0)
    with at(0, 0, 1.18, turn=35): mannequin(.42, SHADE, wear(2, hood=True), r=.36)
    for a, cs in ((-20, (0, 2)), (-72, (1, 0, 1)), (200, (2, 1))):
        with at(1.27*cos(radians(a)), 1.27*sin(radians(a)), .62, turn=a+90): folded([C[c][0] for c in cs], .84, SILVER)
# 앞쪽: 로켓 창 거울과 낮은 달 탁자
with at(-3.2, -3.5, turn=50):
    standing_mirror(SILVER, [(.55, .3), (.6, 1.3), (.5, 2.0), (.28, 2.5), (0, 2.75), (-.28, 2.5), (-.5, 2.0), (-.6, 1.3), (-.55, .3)])
    for s in (-1, 1): slab([(s*.5, .35), (s*.88, .02), (s*.88, .45), (s*.56, 1.0)][::s], .14, ORANGE, .03)
with at(3.25, -3.4):
    disc(.4, .12, SILVER, e=.04)
    disc(.13, .6, SILVER, z=.08, seg=12)
    lathe([(.7, .62), (.92, .72), (.95, .84), (.88, .9), (.01, .9)], MOON, 26)
    crater(.16, -.5, .45, .9)
    for x, y, t, cs in ((-.4, -.2, 20, (0, 1)), (.42, .12, 60, (1, 2))):
        with at(x, y, .9, turn=t): folded([C[c][0] for c in cs], .82, SILVER)
with at(.35, -3.65, turn=25): mannequin(.72, SILVER, wear(0), r=.42)

POST = (-3.3, 3.45, 0)       # 옆으로 누운 로켓 간판
body = smooth([(-1.0, -.42), (-.2, -.52), (.6, -.5), (1.0, -.38), (1.0, .38), (.6, .5), (-.2, .52), (-1.0, .42)], 3)
sign(body, SILVER, WHITE, SILVER, spot=POST, plate_inset=.12)
with piece(2), at(*POST, turn=45):
    with at(-.98, 0, 1.65+.52, lean=-90): lathe([(.41, -.06), (.4, .02), (.28, .26), (.02, .5)], ORANGE, 16)
    for s in (-1, 1): slab([(.72, 1.65+.52+s*.3), (1.32, 1.65+.52+s*.78), (1.3, 1.65+.52+s*.3), (1.0, 1.65+.52+s*.12)][::s], .13, ORANGE, .03)


def deck():
    floor(NAVY, [mat('3A5384'), mat('34507E')], 5)
    for x, y, r, c in ((-1.0, 1.9, .42, SHADE), (3.7, 1.2, .3, ORANGE), (-1.3, -2.9, .3, ORANGE), (1.7, -2.75, .2, SHADE), (-3.9, 1.6, .26, SHADE)):
        disc(r, .03, c, x, y, FLOOR_H, .01, 20)
        disc(r*.72, .035, mat('263B63'), x, y, FLOOR_H, .01, 20)


finish('apollo', floor=deck)
