import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *


def angles(n):
    return [2*pi*i/n for i in range(n)]


def ring(c):
    tube([(.26*cos(t), 0, .32+.26*sin(t)) for t in angles(20)], .06, gold, 8, True)
    disc(.145, .09, gold, z=.55, seg=12)
    ball(.16, c, z=.68, flat=.82)


def necklace(body, c):
    loft([(0,.64,.45,.19), (.09,.72,.48,.21), (.52,1,.59,.28),
          (.65,1.04,.6,.29), (.8,.72,.47,.22), (.97,.6,.42,.2),
          (1,.53,.36,.17)], body)
    path = flow([(-.3,.08,.93), (-.35,-.17,.78), (-.23,-.3,.54),
                 (0,-.33,.38), (.23,-.3,.54), (.35,-.17,.78), (.3,.08,.93)], 3)
    tube(path, .041, gold, 6)
    for x,y,z in path[1::2]:
        ball(.075, bead, x,y,z,8)
    ball(.15, c, 0,-.35,.29, flat=1.14)


cream = mat('FFEBCD')
gold = mat('E9B557', METAL)
caramel = mat('96502E')
panel = mat('AA6238')
pepper = mat('392822')
bead = mat('FFFFFF', GLOSS)


def coil(r,h,n):
    pts = []
    for i in range(24*n+1):
        t = i*pi/12
        a = r*(1+.15*cos(t/n))
        pts.append((a*cos(t),a*sin(t),.068+(h-.136)*i/(24*n)))
    tube(pts,.07,gold)
    for p in (pts[0],pts[-1]): ball(.07,gold,*p,8)


def bracelet(r):
    for j in range(2):
        tube([(r*cos(t),r*sin(t),.06+.102*j) for t in angles(24)],.06,gold,7,True)
    for i in range(5):
        t = i*.42-2.4
        ball(.088,bead,r*cos(t),r*sin(t),.216,8)


length = 3.2
with counter(-2.2, .9, 0, length):
    box(1.4, .9, 1.56, cream, .2, .05, x=-1.25, y=length/2-.53)      # ㄱ자 옆판 받침
    box(1.35,length,1.56,cream,.65,seg=6)
    for z in (0,1.43):
        box(1.39,length+.04,.13,gold,.68,z=z,seg=6)
    for s in (-1,1):
        tube([(.68, i*.052, .78+s*.29*cos(i*pi/10)) for i in range(-18,19)],.053,gold)
    counter_top(cream,r=.69,length=length)
    with at(-.12,-.78,COUNTER_H): register('DB9A40','DCECF3')
    with at(.29,.76,COUNTER_H): reader('E9B557')

with at(1.9,2,turn=32):
    height = stage(1.95, caramel, gold, cream)
    with at(z=height,size=2.35), hero(): necklace(cream,gold)

with at(-3.55,-3.28,turn=90):
    sofa(2.26, caramel, gold, cream)
with at(-.98,-3.05):
    tea_table(.56,.73,cream,gold)

with at(3.28,-2.58,turn=38):
    disc(.61,.1,gold)
    with at(z=.1): coil(.39,.9,3)
    disc(.81,.12,gold,z=1)
    disc(.75,.09,cream,z=1.11)
    with at(z=1.2): bracelet(.42)


def wall():
    crown = [(4.43-i*8.86/40,4.54+.63*sin(i*pi/20)**2) for i in range(41)]
    with at(y=-.04, size=.99):
        back_wall(caramel,gold,panel,crown,lamps=(1.85,3.2))
        wall_sign([(1.04*cos(t),.55*sin(t)) for t in angles(32)],gold,cream)


def shop_floor():
    # 공용 바닥의 가로세로만 9.08에서 9로 줄여 높이는 그대로 둔다.
    start = len(bm.verts)
    floor(cream,[cream],trim=gold)
    bm.verts.ensure_lookup_table()
    for v in bm.verts[start:]:
        v.co.x *= 9/9.08
        v.co.y *= 9/9.08


finish('carbo', floor=shop_floor, wall=wall)
