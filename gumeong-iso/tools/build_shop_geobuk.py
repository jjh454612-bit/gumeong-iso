"""거북이 (보통): 연두와 모래색. 커다란 거북이 등딱지가 그대로 진열대인 섬형."""
import sys
from pathlib import Path
from math import degrees
sys.path.insert(0, str(Path(__file__).parent))
from shop_wear import *

SAGE, DARK, SAND = mat('A5BE93'), mat('7E9E70'), mat('EADFC2')
STONE, WOOD, INK = mat('D9CBA6'), mat('B98F62'), mat('4B4A3C')
C = (SAGE, SAND, DARK)
wear = lambda i, **q: (lambda: jacket(C[i % 3], C[(i+1) % 3], buttons=WOOD, **q))
hexa = lambda r, t=0: [(r*cos(2*pi*i/6+t), r*sin(2*pi*i/6+t)) for i in range(6)]

L = 3.7
with counter(-1.85, 1.95, -45, L):
    staff(-1.38, 0)
    box(COUNTER_D, L, 1.56, STONE, .5, seg=6)
    box(COUNTER_D+.06, L+.06, .16, DARK, .53, seg=6)
    with at(COUNTER_D/2, 0, .82, turn=90):
        for i in range(-2, 3):      # 앞면의 등딱지 무늬
            slab([(x+i*.56, z+(.13 if i % 2 else -.13)) for x, z in hexa(.31)], .07, SAGE if i % 2 else SAND, .02)
    counter_top(SAND, r=.52, ret=False, length=L)
    with at(-.1, -.95, COUNTER_H): register('7E9E70')
    with at(.25, .95, COUNTER_H): reader('7E9E70')

# 가운데: 거북이. 머리는 손님이 들어오는 앞쪽을 본다
with at(.75, -1.35, 0, turn=0):
    for a in (38, 142, 218, 322):     # 발
        with at(1.75*cos(radians(a)), 1.45*sin(radians(a)), 0): loft([(0, .62, .62, .28), (.1, .7, .7, .32), (.3, .6, .6, .28), (.42, .3, .3, .14)], SAND, 4)
    lathe([(1.5, .1), (1.95, .2), (2.05, .36), (1.95, .5), (1.75, .56)], DARK, 32)
    lathe([(1.86, .5), (1.8, .72), (1.55, .98), (1.15, 1.15), (.7, 1.2), (.01, 1.2)], SAGE, 32)
    for a in (-5, 50, 115, 175, 225, 278):       # 등딱지 조각
        with at(1.69*cos(radians(a)), 1.69*sin(radians(a)), .84, turn=a+90, tilt=46): disc(.3, .07, SAND, z=-.02, e=.02, seg=6)
    disc(.62, .08, SAND, z=1.17, seg=6)
    # 머리와 꼬리
    with at(1.55, -1.75, 0):
        tube(flow([(-.5, .55, .5), (-.15, .15, .55), (.1, -.1, .8)]), .24, SAND, 12)
        ball(.44, SAND, .2, -.25, 1.02, 16, .92)
        for s in (-1, 1):
            with at(.2, -.25, 1.1, turn=40): ball(.065, INK, s*.23, -.38, 0, 8)
        with at(.2, -.25, .93, turn=40): tube(arc(.2, -.07, 7, -.43, 0), .02, INK, 5)
    # 등 둘레에 개어 놓은 옷, 꼭대기에 옷 입힌 받침
    for a, cs in ((200, (1, 0)), (250, (2, 1)), (20, (0, 1)), (150, (1, 2)), (85, (0, 2))):
        r = 1.28
        with at(r*cos(radians(a)), r*sin(radians(a)), 1.05, turn=a+90):
            box(.92, .72, .1, SAND, .1, .03, z=-.04)
            with at(0, 0, .06): folded([C[c] for c in cs], .92, WOOD)
    with at(0, 0, 1.22, turn=38): mannequin(.5, WOOD, wear(1, flare=1.08), r=.34)

# 뒤쪽: 둥근 등딱지 테 안의 옷걸이
with at(2.9, 3.65):
    for s in (-1, 1):
        with at(s*1.32, 0, 0, turn=90): 
            slab([(.52*cos(2*pi*i/18), 1.42+1.42*sin(2*pi*i/18)) for i in range(18)], .22, DARK, .06)
            for k in (-1, 1):
                for z in (.72, 1.42, 2.12): slab([(x, z+q) for x, q in hexa(.24)], .05, SAGE, .015, k*.12)
    rail(2.5, 2.35, WOOD, [wear(i) for i in range(5)], feet=False)
# 왼쪽 앞: 아치 거울
with at(-3.55, -2.6, turn=55):
    standing_mirror(DARK, [(.55, .1), (.55, 1.7)]+[(.55*cos(pi*i/10), 1.95+.55*sin(pi*i/10)) for i in range(11)]+[(-.55, 1.7), (-.55, .1)])
with at(-2.2, -3.75, turn=35): mannequin(.75, WOOD, wear(2), r=.4)

POST = (-3.62, -.45, 0)
sign([(1.02*cos(2*pi*i/28), .66*sin(2*pi*i/28)) for i in range(28)], DARK, SAND, DARK, SAND, spot=POST)
with piece(2), at(*POST, turn=45):
    for x, z in ((-.82, .5), (.82, .5), (-.82, -.5), (.82, -.5)): ball(.2, SAGE, x, .06, 2.31+z, 10)
    ball(.25, SAGE, 0, .06, 2.31+.8, 12)
finish('geobuk')
