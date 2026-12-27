import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_cosmetics import *

bark, wood, sap, leaf, ivory = map(mat,('885637','BA8051','E7BD84','90B560','FFF1D2'))

def rings(r,h):
    disc(r,.07,sap,z=h-.07,e=.025)
    for k in (.38,.71):
        tube([(k*r*cos(i*pi/12),k*r*sin(i*pi/12),h) for i in range(24)],.016,wood,5,True)

with counter(.66,2.2,-90,3.38):
    staff(-1.29,0)
    with at(z=.81,tilt=90):
        disc(.81,3.3,bark,z=-1.65,e=.09)
        rings(.73,1.7)
        with at(tilt=180): rings(.73,1.7)
    box(1.16,3.39,.24,sap,.29,z=1.48)
    with at(-.04,-.74,COUNTER_H): register('77984D')
    with at(.04,.81,COUNTER_H,size=.68,turn=90): mirror(wood,bark)

sign(rr(2,1.24,.24),bark,sap,wood,bark,spot=(3.58,3.49,0))
with at(-2.72,2.72,turn=36):
    # 나무의 앞을 열고 안쪽에 선반을 끼운다.
    arcpts = [radians(-32+244*i/28) for i in range(29)]
    shell = [(r*cos(a),r*sin(a)) for r,seq in ((1.19,arcpts),(.97,arcpts[::-1])) for a in seq]
    with at(z=1.79,tilt=-90): slab(shell,3.58,bark,.065)
    for z in (.3,1.75,3.44):
        disc(.99,.14,sap,z=z)
    rings(.96,3.64)
    for i,z in enumerate((.44,1.89)):
        for k in (-1,1):
            with at(k*.43,-.23,z,size=.91):
                (squeeze if i*k>0 else cream)(ivory,wood,leaf)
    for s in (-1,1):
        tube([(s,0,2.51),(s*1.4,0,2.9),(s*1.57,0,3.42)],[.32,.23,.18],wood,10)
        ball(.48,leaf,s*1.56,0,3.44,flat=.73)

for x,y,h,item in ((-3.56,-.51,1.12,brushes),(-2.76,-3.56,.74,cream),
                    (-.36,-3.58,1.1,perfume),(-.35,-.55,.87,squeeze),
                    (1.98,-2.61,.68,compact),(3.57,-1.68,.9,cream)):
    with at(x,y,turn=37):
        lathe([(.81,0),(.78,.14),(.62,h*.63),(.71,h-.09),(.71,h)],wood)
        for i in range(10):
            a = i*pi/5
            tube([(r*cos(a),r*sin(a),z) for r,z in ((.78,.075),(.615,h*.63),(.694,h-.09))],
                 [.065,.035,.022],bark,6)
        rings(.65,h+.045)
        with at(z=h+.045,size=1.15): item(ivory,wood if x<0 else leaf,bark)
finish('olive',30000)
