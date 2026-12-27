"""티아라와 귀 · 고급. 대관식 계단과 은빛 왕관."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *

LILAC, VELVET = mat('CEB5E5'), mat('9470B6')
PEARL, TILE = mat('FFF9FF'), mat('E1D5EF')
SILVER, GEM = mat('C3C6D5',METAL), mat('9863D5',GLOSS)


def crown(body):
    # 여섯 봉우리 사이를 둥글게 파낸 왕관
    angles = [pi*i/18 for i in range(36)]
    def rim(r,h,k):
        return [((r+.1*u)*cos(a),(r+.1*u)*sin(a),h+k*u)
                for a in angles for u in [((1+cos(6*a))/2)**2]]
    skin([rim(.49,0,0),rim(.56,.35,.42),rim(.49,.35,.42),rim(.41,0,0)],
         body,closed=True)
    tube(rim(.527,.35,.42),.039,SILVER,6,True)
    tube(rim(.49,.06,0)[::2],.06,SILVER,6,True)
    for i in range(6):
        with at(turn=60*i):
            ball(.088,PEARL,.626,0,.78,8)
            ball(.096,GEM,.55,0,.32,8,1.45)


def podium(h):
    disc(.74,.14,SILVER)
    disc(.61,h-.28,LILAC,z=.14,seg=18)
    disc(.76,.1,SILVER,z=h-.14)
    disc(.69,.04,VELVET,z=h-.04)


def ear():
    edge = [(-.22,.06),(-.35,.25),(-.34,.58),(-.53,1.1),(-.48,1.49),
            (-.16,1.72),(.22,1.71),(.49,1.45),(.52,1.07),(.33,.64),(.19,.19),(0,.05)]
    slab(smooth(edge,3),.28,LILAC,.065)
    tube(flow([(-.22,-.14,.68),(-.4,-.14,1.2),(-.17,-.14,1.54),
               (.23,-.14,1.47),(.35,-.14,1.13),(.04,-.14,.61),(-.04,-.14,.42)]),.084,SILVER)
    tube(flow([(-.28,-.14,.55),(-.05,-.14,.78),(-.13,-.14,1.12),(.1,-.14,1.21)]),.069,SILVER)
    ball(.11,GEM,-.09,-.17,.29)
    tube([(-.09,-.23,.29),(-.09,-.34,-.04)],.036,SILVER)
    ball(.145,GEM,-.09,-.35,-.2,flat=1.45)


L = 3.05
with counter(-2.05,-2.52,0,L):
    box(1.32,L,1.56,LILAC,.59,.055,seg=6)
    box(1.37,L+.05,.16,SILVER,.6,seg=6)
    counter_top(PEARL,r=.68,ret=False,length=L)
    with at(.66,0,turn=90):
        for s in (-1,1):
            tube(flow([(0,0,.38),(s*.36,0,.94),(s*.72,0,1.03),
                       (s*.62,0,.68),(s*.42,0,.78)]),.053,SILVER)
        ball(.15,GEM,0,0,1,flat=1.48)
    with at(-.12,-.79,COUNTER_H): register('9885AE')
    with at(.26,.8,COUNTER_H): reader('AE9BC6')

sign(rr(1.92,1.1,.45,5),VELVET,LILAC,SILVER,spot=(-3.6,3.58,0))

for i,(w,d,h) in enumerate(((5.42,3.86,.55),(4.1,2.82,.67),(2.45,1.9,.78))):
    z = (0,.55,1.22)[i]
    with at(0,4.39-d/2,z):
        box(w,d,h-.1,LILAC,.4,.06,seg=5)
        box(w+.05,d+.05,.1,SILVER,.42,.03,z=h-.12,seg=5)
        box(w-.06,d-.06,.065,TILE,.38,.025,z=h-.065,seg=5)

for y,z,xs,size in ((1.05,.55,(-1.69,0,1.69),.74),(2.03,1.22,(-.98,.98),.69),(3.43,2,(0,),1.37)):
    for x in xs:
        with at(x,y,z,turn=45,size=size):
            disc(.66,.1,VELVET,seg=16)
            with at(z=.1): crown(LILAC if x else SILVER)

for s in (-1,1):
    with at(3.5*s,1.55):
        podium(1.24)
        with at(z=1.24,turn=45): crown(PEARL)

with at(2.07,-2.66,turn=45):
    podium(.84)
    disc(.076,.6,SILVER,z=.84)
    with at(z=1.34,turn=-14): ear()


def tiles():
    box(9+WIDE,9,FLOOR_H,LILAC,.1,.02,x=WIDE/2)
    n = 8
    k = (8.16+WIDE)/n
    for i in range(n):
        for j in range(6):
            with at(-4.08+k*(i+.5),(j-2.5)*1.36,FLOOR_H):
                loft([(0,k-.03,1.33,.24),(.012,k-.03,1.33,.24)],TILE if (i+j)%2 else PEARL,1)


finish('tiara',limit=30000,floor=tiles)
