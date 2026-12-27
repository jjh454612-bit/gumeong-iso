"""어디야 (고급): 길을 잃은 나그네의 카페. 바닥이 통째로 옛 지도이고 점선을 따라가면 계산대가 나온다."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_cafe import *

NAVY, BLUE, PAPER = mat('2F4B7C'), mat('4C73B0'), mat('F1DEB4')
WOOD, OAK, LAND, RED, GOLD = mat('8A5A3A'), mat('B98453'), mat('DFC08A'), mat('D5533F'), mat('D9B26A', METAL)


def plate(points, color, z):
    """바닥에 납작하게 붙는 모양 (x, y)"""
    m = shop_kit._stack[-1]
    v = [shop_kit.bm.verts.new(m @ Vector((x, y, z))) for x, y in points]
    for t in tessellate_polygon([[Vector((x, y, 0)) for x, y in points]]):
        f = shop_kit.bm.faces.new([v[i] for i in t])
        f.normal_update()
        if f.normal.z < 0: f.normal_flip()
        f.material_index = color


import shop_kit
Z = FLOOR_H


def ground():
    box(9.08, 9.08, FLOOR_H, NAVY, .1, .02)
    wob = lambda i: .09*sin(i*2.3)+.05*sin(i*5.1)
    n = 14
    edge = []
    for k, (ax, ay, dx, dy) in enumerate(((-1, -1, 1, 0), (1, -1, 0, 1), (1, 1, -1, 0), (-1, 1, 0, -1))):
        for i in range(n):
            t = 8.4*i/n
            q = wob(i+k*n)
            edge.append((ax*4.2+dx*t+(-dy)*q, ay*4.2+dy*t+dx*q))
    plate(edge, PAPER, Z+.01)
    for cx, cy, r, s in ((-2.0, -2.6, 1.25, 1), (2.9, 2.4, 1.3, 4), (1.4, -3.0, .9, 7), (-.2, 1.2, .8, 2), (3.4, -.9, .6, 5)):
        plate(smooth([(cx+r*(1+.28*sin(i*1.9+s))*cos(2*pi*i/9), cy+r*(.75+.2*cos(i*2.7+s))*sin(2*pi*i/9)) for i in range(9)], 3), LAND, Z+.018)
    way = flow([(4.1, -1.9, 0), (2.9, -1.75, 0), (1.6, -1.3, 0), (.9, -.2, 0), (.1, .5, 0), (-.7, .35, 0), (-1.3, .75, 0)], 8)
    for i in range(0, len(way)-1, 2):
        a, b = Vector(way[i]), Vector(way[i+1])
        t = (b-a).normalized()*.13; s = Vector((-t.y, t.x, 0))*.5; c = (a+b)/2
        plate([(c-t-s).to_tuple()[:2], (c+t-s).to_tuple()[:2], (c+t+s).to_tuple()[:2], (c-t+s).to_tuple()[:2]], RED, Z+.028)
    for t in (45, -45):
        with at(-1.75, 1.1, turn=t): plate([(-.42, -.09), (.42, -.09), (.42, .09), (-.42, .09)], RED, Z+.03+t*.0001)


L = 3.4
with counter(-2.35, 2.05, -90, L):
    box(COUNTER_D-.05, L-.05, 1.56, NAVY, .1)
    with at(COUNTER_D/2-.03, 0, 0, turn=90):
        for i in range(8): box(.36, .07, 1.36, BLUE if i % 2 else NAVY, .04, .02, x=-1.46+i*.417, z=.08, seg=1)
    counter_top(OAK, r=.12, ret=False, length=L)
    with at(-.1, .05, COUNTER_H): register('2F4B7C')
    with at(.3, 1.05, COUNTER_H): reader('B98453')
    with at(-.02, -1.05, COUNTER_H, turn=-90): machine(BLUE)
with at(1.35, 3.55): case(2.3, NAVY, OAK, ((OAK, CREAM), (mat('F0A5A0'), CREAM), (COFFEE, OAK)))


def backpack(c, s=1):
    with at(size=s):
        loft([(0, .62, .4, .12), (.06, .74, .5, .16), (.55, .72, .48, .18), (.82, .56, .38, .16), (.9, .34, .22, .1)], c, 3)
        box(.52, .2, .34, OAK, .08, .06, y=-.3, z=.1)
        box(.6, .1, .3, OAK, .08, .04, y=-.25, z=.56)
        ball(.045, GOLD, 0, -.32, .6, 8)
        with at(0, 0, 1.0, lean=90):
            disc(.15, .84, CREAM, z=-.42, seg=14)


# 큰 나침반 탁자
with at(2.35, .6):
    disc(.6, .1, OAK, seg=20); disc(.16, .9, WOOD, z=.05, seg=12)
    disc(1.1, .16, OAK, z=.86, e=.05, seg=32)
    tube([(1.0*cos(2*pi*i/28), 1.0*sin(2*pi*i/28), 1.03) for i in range(28)], .055, GOLD, 6, True)
    disc(.95, .03, CREAM, z=1.01, e=.01, seg=30)
    for k in range(4):
        with at(z=1.045, turn=90*k): plate([(.0, .62), (-.1, .1), (.1, .1)], NAVY, 0)
    with at(z=1.09, turn=38):
        for s, c in ((1, RED), (-1, BLUE)): skin([[(-.15, 0, 0), (.15, 0, 0), (.15, 0, .05), (-.15, 0, .05)], [(-.01, s*.72, .0), (.01, s*.72, 0), (.01, s*.72, .05), (-.01, s*.72, .05)]], c)
        ball(.09, GOLD, 0, 0, .05, 10)
    for a in (-65, 25, 125):
        with at(turn=a):
            with at(1.62, 0):
                disc(.42, .58, WOOD, e=.06, seg=16); disc(.36, .04, OAK, z=.57, e=.01, seg=16)
# 지도 펼친 네모 탁자
with at(-2.35, -2.3, 0, turn=0):
    box(1.75, 1.1, .14, WOOD, .06, .04, z=.88)
    for sx in (-1, 1):
        for sy in (-1, 1): box(.14, .14, .9, WOOD, .03, .02, x=sx*.7, y=sy*.4, seg=1)
    with at(.05, 0, 1.03, turn=-8):
        box(1.0, .7, .03, CREAM, .03, .01)
        plate(smooth([(-.3, -.1), (-.1, .2), (.25, .15), (.3, -.12), (0, -.2)], 3), LAND, .036)
    with at(-.62, .3, 1.02): mug(BLUE)
    with at(.68, -.32, 1.02): mug(BLUE)
    for s in (0, 180):
        with at(turn=s):
            with at(0, 1.15):
                box(.95, .62, .14, OAK, .06, .04, z=.5)
                for x in (-.38, .38):
                    box(.11, .11, .52, WOOD, .02, .015, x=x, y=-.22, seg=1)
                    box(.11, .11, 1.35, WOOD, .02, .015, x=x, y=.26, seg=1)
                for z in (.82, 1.12): box(.92, .09, .18, OAK, .04, .03, y=.26, z=z)
with at(-3.85, -2.3, 0, turn=60): backpack(mat('C9713B'), 1.15)
with at(1.9, -3.6, 0):
    box(1.0, .8, .62, WOOD, .06, .04); box(1.06, .1, .12, OAK, .03, .02, y=-.39, z=.25)
    with at(0, 0, .62, turn=20): backpack(BLUE, 1.0)
# 갈림길 표지판
with at(3.65, 3.65):
    lathe([(.5, 0), (.42, .12), (.16, .2), (.01, .22)], mat('9FB26E'), 14)
    tube([(0, 0, .1), (0, 0, 3.0)], .1, WOOD, 8)
    for z, t, s, c in ((2.55, 28, 1, OAK), (2.05, 55, -1, BLUE), (1.55, 38, 1, OAK)):
        with at(0, 0, z, turn=t): slab([(-.62*s, -.17), (.55*s, -.17), (.85*s, 0), (.55*s, .17), (-.62*s, .17)][::s], .13, c, .03, -.14)
ragged = [(1.05, -.5), (1.12, -.2), (1.04, .05), (1.12, .3), (1.03, .52), (-1.03, .55), (-1.1, .25), (-1.02, 0), (-1.12, -.25), (-1.04, -.52)]
sign(ragged, WOOD, CREAM, NAVY, spot=(-3.7, -.7, 0))
def wide_ground():      # 지도 바닥은 통째로 앞으로 늘인다
    start = len(bm.verts)
    ground()
    bm.verts.ensure_lookup_table()
    for v in bm.verts[start:]: v.co.x = -4.54+(v.co.x+4.54)*(9.08+WIDE)/9.08


finish('eodiya', floor=wide_ground)
