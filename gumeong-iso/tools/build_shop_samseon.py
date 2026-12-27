import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_shoes import *

black, red, dark, wood, honey, jade = colors('292327','BB3529','71261F','BB7745','F2BD73','79B7AC')
gold=mat('E3AF56',METAL)
with counter(-2.1,-.84,0,2.72):
    till(2.72,red,black,gold,'302428')

    with at(.63,0,.84,turn=90):
        frame(2.21,1.01,.026,gold,.12)
# 달문
with at(-2.33,2.58,turn=27):
    for y,r,c in ((0,.185,dark),(-.17,.042,gold)):
        tube([(1.85*cos(i*pi/24),y,1.44+1.85*sin(i*pi/24)) for i in range(-6,31)],r,c,10)
    for s in (-1,1):
        box(.68,.74,.23,black,x=s*1.56)
        box(.7,.77,.07,gold,x=s*1.56,z=.22)
        with at(s*1.04,0,1.99):
            tube([(0,0,0),(0,0,1)],.026,gold)
            ball(.32,red,z=.32,seg=16,flat=1.21)
            for z in (-.07,.65): disc(.154,.074,gold,z=z)
            disc(.052,.28,red,z=-.35)

with at(2.01,.57):
    disc(1.15,.19,black)
    lathe([(.89,.19),(.62,.36),(.56,.85),(1.14,1)],dark)
    disc(1.98,.19,red,z=1)
    disc(1.99,.05,gold,z=1.05)
    disc(.72,.12,black,z=1.19)
    disc(1.14,.09,gold,z=1.31)
    disc(1.09,.13,red,z=1.4)
    with at(z=1.53,turn=35),hero(): chunky(2.16,honey,milk,black)
    for i,c in enumerate((jade,honey,red,jade)):
        with at(turn=90*i+29):
            with at(0,-1.6,1.19): low(1.04,c)

for x,y,n,c in [(-3.47,-3.45,3,honey),(3.5,3.36,2,red)]:
    with at(x,y):
        for i in range(n):
            disc(.76,.51,honey,z=i*.51)
            disc(.78,.084,wood,z=i*.51+.04)
        tube([(.725*cos(k*pi/16),.725*sin(k*pi/16),n*.51) for k in range(32)],.055,honey,6,True)
        with at(z=n*.51,turn=32): high(1.23,c)
with at(.51,-3.66): sofa(3.53,dark,gold,red)


def wall():
    back_wall(black,gold,dark,lamps=())
    for x in (-3.68,-.78):
        with at(x,3.77,3.59):
            tube([(0,.54,.55),(0,0,.55),(0,0,.21)],.04,gold)
            ball(.29,red,flat=1.23)
            for z in (-.38,.31): disc(.15,.07,gold,z=z)
            disc(.05,.19,red,z=-.57)
    wall_sign(rr(2.1,1.13,.18),gold,red,x=1.93)


def tiles():
    floor(dark,[black],6,gold,gap=.095)
    n = round((8.24+WIDE)/(8.24/6))
    for i in range(1,n):
        for j in range(-2,3):
            with at(-4.12+i*(8.24+WIDE)/n,j*8.24/6,FLOOR_H+.013,turn=45):
                box(.19,.19,.014,gold,.027,.005,seg=1)


finish('samseon',30000,floor=lambda: bounded(tiles),wall=lambda: bounded(wall))
