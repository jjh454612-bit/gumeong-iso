import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_shoes import *

navy, blue, deep, tan, sky, rose = colors('243354','394D76','161E36','E4AC51','97C4D0','CB8070')
gold=mat('ECC468',METAL)
light=mat('FFE7AE',LIT)
with counter(-2.05,-.34,0,2.76):
    till(2.76,navy,deep,gold,'202744')
    with at(.63,0,.83,turn=90):
        frame(2.29,1.04,.03,gold,.15)
        for s in (-1,1):
            frame(.45,.79,.018,gold,.07,x=s*.81)
with at(-1.41,-3.72): sofa(3.52,navy,gold,blue)

with at(-3.63,2.86):
    box(1.36,1.25,.19,navy)
    box(.82,.84,4.03,navy,z=.19)
    box(1.05,1.03,.09,gold,z=4.22)
    box(1.27,1.21,.21,blue,z=4.31)
    for i in range(19):
        w=.55 if i%4==0 else .26
        box(w,.045,.046,gold,.02,.012,x=.34-w/2,y=-.42,z=.44+i*.2,seg=1)
    with at(.41,0,2.84,turn=90):
        tube([(.42*cos(i*pi/12),0,.42*sin(i*pi/12)) for i in range(24)],.109,gold,10,True)
        box(.19,.18,1.54,gold,z=-1.94)
        for z in (-1.91,-1.53): box(.34,.18,.18,gold,x=.18,z=z)

for i,c in enumerate((rose,sky,tan,milk,deep)):
    h=.59*(i+1)
    d=1 if i<4 else 1.96
    with at(2.23,-1.84+i+(d-1)/2):
        box(3.21,d,h-.09,navy,.11)
        box(3.24,d,.09,gold,z=h-.09)
        with at(1.607,0,h/2,turn=90):
            frame(d-.16,h-.22,.022,gold,.07)
        box(3.09,d-.08,.05,blue,z=h)
        if i<4:
            with at((-1)**i*.73,0,h+.05,turn=9): low(1.43,c)
        else:
            disc(1.07,.1,light,z=h+.05)
            disc(1.12,.09,gold,z=h+.15)
            disc(1.13,.045,light,z=h+.18)
            with at(z=h+.24,turn=29),hero(): chunky(2.2,deep,milk,milk)


def wall():
    back_wall(deep,gold,blue,lamps=(3.74,))
    wall_sign(rr(2.1,1.18,.33),gold,navy,size=1.5,x=-1.95,z=3.48)


finish('naki',30000,floor=lambda: bounded(lambda: floor(deep,[navy],5,gold)),wall=lambda: bounded(wall))
