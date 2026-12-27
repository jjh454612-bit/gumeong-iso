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


teal = mat('164653')
tile = mat('37717B')
gold = mat('EBC06C', METAL)
bead = mat('6CC48A', GLOSS)
ruby = mat('E42A61', GLOSS)
blue = mat('3185EA', GLOSS)
amber = mat('FF942D', GLOSS)
ivory = mat('FFF0CB')

sign([(1.01*cos(t),.91*sin(t)) for t in angles(32)], gold, ivory, gold)


def sprig(x,y,z,s,h):
    with at(x,y,z,lean=s*48):
        ball(h,gold,seg=8,flat=2.3)


with piece(2), at(*SIGN, turn=45):
    sprig(.77,0,3.27,1,.13)
    sprig(.69,0,3.46,0,.105)

with counter(.9, 1.35, -90):
    box(1.4, .9, 1.56, teal, .2, .05, x=-1.25, y=COUNTER_L/2-.53)      # ㄱ자 옆판 받침
    box(1.35,4.9,1.56,teal,.18)
    box(1.39,4.94,.16,gold,.19)
    counter_top(teal)
    with at(-.12,-1.37,COUNTER_H): register('164653','DCECF3')
    with at(.29,1.36,COUNTER_H): reader('EBC06C')
    with at(.68,0,turn=90):
        for s in (-1,1):
            x = s*1.92
            tube([(x,0,.1),(x,0,1.45)],.049,gold)
            for d in (-1,1):
                tube([(x,0,.65),(x+d*.34,0,1.24)],.041,gold)
                with at(x+d*.39,0,1.31,lean=30*d):
                    ball(.083,gold,seg=8,flat=2.45)


def drop(x,z,c,k=1):
    with at(x,0,z,size=k):
        disc(.037,.22,gold,z=-.2,seg=8)
        ball(.096,gold,z=-.21,seg=8)
        lathe([(.035,-.68),(.148,-.635),(.197,-.53),(.185,-.43),
               (.075,-.235),(.036,-.215)],c,10)


def branch(points,r=.072):
    tube(flow([(x,0,z) for x,z in points],3),r,gold)
    x,z = points[-1]
    sprig(x,0,z,1 if x>0 else -1,r*1.55)


island = (-.1, -2.35)
with at(*island):
    disc(1.7,.18,gold,seg=40)
    disc(1.65,.68,teal,z=.15,seg=40)
    disc(1.7,.11,gold,z=.8,seg=40)
    disc(1.62,.06,tile,z=.9,seg=40)
    for i in range(8):
        with at(turn=45*i+12), at(0,-1.30,.96):
            if i%2:
                with at(size=.82): necklace(teal,ruby if i==1 else bead)
            else:
                box(.75,.58,.12,ivory,.09)
                with at(z=.12): ring((blue,ruby,bead,amber)[i//2])

with at(*island,z=.96,turn=49,size=1.2), hero():
    disc(.74,.18,teal)
    disc(.65,.09,gold,z=.17)
    tube(flow([(0,0,.24),(-.11,0,1.58),(.08,0,2.57),(-.39,0,3.46)],4),
         [.32,.2,.16,.136,.129,.118,.107,.1,.094,.087,.08,.07,.05],gold)
    branch([(-.1,1.53),(-.54,2.03),(-1,2.24),(-1.27,2.64)])
    branch([(-.51,2.01),(-.68,2.58),(-.94,3.04)])
    branch([(0,2.21),(.47,2.8),(.85,3.25)])
    branch([(-.1,1.56),(.52,1.97),(1.13,2.02),(1.43,2.29)])
    for x,z,s in [(-.28,3.26,1),(-1.15,2.4,0),(.48,2.88,-1),(.99,2.12,0),(.56,1.99,-1)]:
        sprig(x,0,z,s,.094)
    for x,z,c in [(-1,2.25,bead),(-.53,2.04,ruby),(-.26,3.15,ruby),
                  (.62,2.99,blue),(.51,1.97,blue),(1.13,2.03,amber)]:
        drop(x,z,c,1.12)

for x,c in ((-3.72,blue),(3.72,ruby)):
    with at(x,-3.72,turn=35):
        disc(.73,.14,gold)
        disc(.69,.64,teal,z=.12)
        disc(.73,.09,gold,z=.75)
        with at(z=.84):
            disc(.33,.11,gold,seg=16)
            branch([(0,.08),(-.06,.62),(.02,1.16),(.18,1.35)])
            for s in (-1,1):
                branch([(0,.8),(.34*s,1.16),(.57*s,1.3)],.048)
                drop(.44*s,1.22,c if s<0 else bead)

def shop_floor():
    # 공용 바닥의 가로세로만 9.08에서 9로 줄여 높이는 그대로 둔다.
    start = len(bm.verts)
    floor(teal,[tile],6)
    bm.verts.ensure_lookup_table()
    for v in bm.verts[start:]:
        v.co.x *= 9/9.08
        v.co.y *= 9/9.08


finish('bolgaji', floor=shop_floor)
