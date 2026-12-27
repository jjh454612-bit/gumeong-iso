"""앞다방 (보통): 옛날 동네 다방. 자주색 높은 의자가 마주 보고, 어항이 자리를 나눈다. 계산대는 뒤쪽."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_cafe import *

WINE, WOOD, OAK, GOLD = mat('8E2F4C'), mat('6B4029'), mat('9A6440'), mat('D9B26A', METAL)
WATER, IVORY = mat('9FDDE6', GLOSS), mat('F8E9CC')

L = 3.6
with counter(1.55, 2.0, -90, L):
    box(COUNTER_D, L, 1.56, WOOD, .3, seg=5)
    box(COUNTER_D+.06, L+.06, .14, OAK, .33, seg=5)
    with at(COUNTER_D/2, 0, 0, turn=90):
        for x in (-1.15, -.38, .38, 1.15):
            box(.62, .07, .95, OAK, .06, .025, x=x, z=.32)
            ball(.05, GOLD, x, -.06, .8, 8)
    counter_top(OAK, r=.36, ret=False, length=L)
    with at(-.1, -.1, COUNTER_H): register('4E3A30')
    with at(.3, .8, COUNTER_H): reader('D9B26A')
    with at(-.02, -1.12, COUNTER_H, turn=-90): machine(OAK, IVORY)
    for i, c in enumerate((COFFEE, IVORY)):
        with at(-.2+.42*i, 1.42, COUNTER_H):
            disc(.17, .36, c, seg=14); disc(.18, .09, GOLD, z=.34, seg=14)

# 어항: 물은 뒤판과 바닥으로만 보여 주고 물고기는 크게
with at(-1.3, .55, 0):
    box(1.95, .95, .82, WOOD, .1, .05)
    for x in (-.48, .48): box(.8, .05, .5, OAK, .06, .02, x=x, y=-.48, z=.16)
    box(1.95, .95, .1, OAK, .1, .03, z=.8)
    box(1.8, .1, 1.05, WATER, .03, .02, y=.36, z=.9)
    box(1.8, .8, .14, mat('EBCF95'), .05, .03, z=.88)
    for sx in (-1, 1):
        for sy in (-1, 1): box(.08, .08, 1.12, GOLD, .02, .01, x=sx*.9, y=sy*.4, z=.88, seg=1)
    for z in (1.95,): 
        for sy in (-1, 1): box(1.88, .1, .1, GOLD, .03, .02, y=sy*.4, z=z)
        for sx in (-1, 1): box(.1, .88, .1, GOLD, .03, .02, x=sx*.9, z=z)
    for x, y, h in ((-.7, .2, .7), (-.5, .25, .5), (.72, .2, .62)):
        tube(flow([(x, y, 1.0), (x+.09, y, 1.0+h*.35), (x-.07, y, 1.0+h*.7), (x+.04, y, 1.0+h)], 3), [.07]*6+[.06, .05, .04, .02], mat('57A86B'), 6)
    for x, z, s, c in ((-.18, 1.55, 1, 'F58A3C'), (.42, 1.3, -1, 'F2C341'), (.2, 1.78, 1, 'E8556A')):
        m = mat(c)
        with at(x, -.12, z):
            ball(.17, m, 0, 0, 0, 12, .85)
            skin([[(-s*.12, -.03, 0), (-s*.12, .03, 0), (-s*.12, .03, .02), (-s*.12, -.03, .02)], [(-s*.34, -.03, -.13), (-s*.34, .03, -.13), (-s*.34, .03, .14), (-s*.34, -.03, .14)]], m)
            ball(.035, DARK, s*.09, -.14, .04, 6)
    ball(.12, IVORY, -.35, -.05, 1.05, 10, .6)

# 마주 보는 자리 셋
def seats(x, y, turn, w=1.5):
    with at(x, y, 0, turn=turn):
        box(w-.1, .8, .13, OAK, .1, .05, z=.92)
        disc(.36, .08, DARK, seg=16); disc(.09, .9, DARK, z=.05, seg=10)
        with at(-.35, .08, 1.05): mug(IVORY)
        with at(.35, -.08, 1.05): mug(IVORY)
        with at(0, .05, 1.05):
            disc(.1, .2, IVORY, seg=12)
            for i, c in enumerate(('F2A0AE', 'F7D26B', 'F2A0AE')): ball(.08, mat(c), .08*cos(2.1*i), .08*sin(2.1*i), .28+.03*i, 8)
        for s in (0, 180):
            with at(turn=s):
                with at(0, 1.02): booth(w, WINE, WOOD)


seats(-2.9, -2.4, 90, 1.7)
seats(.55, -2.95, 90, 1.7)
seats(-3.35, 2.75, 0, 1.7)
# 문가의 우산꽂이 대신 큰 화분
with at(3.75, -.9):
    lathe([(.3, 0), (.36, .04), (.44, .6), (.36, .62), (.01, .56)], OAK, 18)
    for i in range(7):
        a = 2*pi*i/7
        tube(flow([(0, 0, .5), (.18*cos(a), .18*sin(a), 1.05), (.5*cos(a), .5*sin(a), 1.2+.15*(i % 2))], 3), [.04, .07, .1, .12, .1, .06, .02], mat('4F8F55'), 6)
outline = smooth([(-1.0, -.5), (0, -.56), (1.0, -.5), (1.08, 0), (1.0, .46), (.5, .52), (0, .68), (-.5, .52), (-1.0, .46), (-1.08, 0)], 3)
sign(outline, WOOD, IVORY, WOOD, spot=(3.65, 3.6, 0))
finish('appda')
