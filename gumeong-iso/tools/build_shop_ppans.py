import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_shoes import *

oak, wood, sky, red, green, yellow = colors('976344','DBAB77','628FC2','D46B58','74A379','EFB94C')
cloth = [sky,red,green,yellow]
with counter(0,2.03,-90,3.4):
    till(3.4,wood,oak,oak,'EFE2CA')

for i,(x,y,a) in enumerate([(-3.86,-.65,90),(3.83,1.57,90)]):
    with at(x,y,turn=a):
        for s in (-1,1):
            disc(.15,3.18,oak,2.63*s)
            ball(.155,wood,2.63*s,0,3.17,10)
            disc(.23,.19,wood,2.63*s)
            disc(.18,.09,wood,2.63*s,z=2.98)
        def height(u): return 2.48+.068*u*u
        tube([(u,0,height(u)) for u in [2.63*j/16 for j in range(-16,17)]],.034,milk)
        for j in range(-1,2):
            u=j*1.55
            with at(u,0,height(u)):
                if j:
                    with at(.03,0,-.68,lean=-65): high(1.12,cloth[i*2+(j+1)//2])
                else:
                    for s in (-1,1):
                        box(.55,.22,.66,cloth[2*i],.09,x=s*.29,z=-.86)
                    box(1.13,.23,.44,cloth[2*i],.09,z=-.54)
                    box(1.16,.25,.13,milk,z=-.2)
                box(.145,.16,.43,wood,z=-.24,seg=1)

for i,(x,y) in enumerate([(-2.64,-2.89),(-2.58,-1.12),(2.56,3.26)]):
    with at(x,y):
        lathe([(.52,0),(.57,.08),(.73,.82),(.69,.87),(.62,.72)],wood)
        for z in (.21,.49,.78): disc(.59+.18*z,.072,oak,z=z)
        for j in (-1,1):
            with at(0,.26*j,.852,turn=9): low(1.03,cloth[(i+j)%4])
for i in range(2):
    with at(-.28+i*1.76,-3.62):
        box(1.57,1.18,.67,oak)
        for j in range(3): box(1.6,1.21,.19,wood,z=.04+j*.23)
        with at(z=.69,turn=32): high(1.36,cloth[i])
sign(rr(1.96,1.18,.18),oak,wood,oak,spot=(-2.72,3.51,0))
finish('ppans',30000)
