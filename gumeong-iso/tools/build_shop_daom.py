import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_cosmetics import *

navy, panel, creamwhite = map(mat,('202F50','384769','FFF0CE'))
gold = mat('DDAE57',METAL)
with counter(-2.15,.67,0,2.87):
    desk(2.87,navy,gold,creamwhite,'C79946')
    with at(.68,0,.78,turn=90): frame(1.94,1.02,.031,gold,.17)

# 활 모양 선반의 양 끝은 손님 쪽으로 휘어진다.
def curve(x):
    return 3.5-.082*x*x

with at(1.57,0):
    bow = [(x,curve(x)+s*.56) for s in (-1,1)
           for x in [s*i*.125 for i in range(19,-20,-1)]]
    for z,h,c in ((.48,.96,navy),(.15,.12,gold),(.96,.12,gold),
                  (1.09,.14,creamwhite),(2.19,.12,gold),(2.32,.14,creamwhite)):
        with at(z=z,tilt=-90): slab(bow,h,c,.048)
    for x in (-2.15,0,2.15):
        disc(.126,.97,gold,x,curve(x)+.34,1.16)
    for x in (-1.64,.9):
        with at(x,curve(x),1.16,size=.91): cream(creamwhite,gold,navy)
    with at(0,curve(0),2.39): perfume(creamwhite,gold,gold)
    for x in (-1.9,1.9):
        with at(x,curve(x),2.39):
            cream(creamwhite,creamwhite,gold)
            for i in range(7):
                a = i*pi*2/7
                tube([(0,0,.62),(.31*cos(a),.31*sin(a),.78+.09*cos(2*a))],.044,gold,6)
                ball(.176,gold if i%3 else creamwhite,.31*cos(a),.31*sin(a),.78+.09*cos(2*a),10)
            ball(.23,creamwhite,z=.89)

with at(2.04,-.77):
    t = stage(1.61,navy,gold,creamwhite)
    with at(z=t,turn=39,size=2.49), hero(): perfume(creamwhite,gold,navy)
with at(-3.55,-2.86,turn=90): sofa(2.6,navy,gold,creamwhite)
with at(-1.8,-2.95):
    t = tea_table(.65,.72,creamwhite,gold)
    with at(z=t,turn=45): compact(navy,gold,creamwhite)

def wall():
    bounded(lambda: back_wall(navy,gold,panel))
    wall_sign(rr(1.96,1.12,.32),gold,creamwhite,size=1.57)

finish('daom',30000,floor=tiles(navy,[creamwhite],5,gold),wall=wall)
