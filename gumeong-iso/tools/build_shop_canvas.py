import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_shoes import *

wood, oak, red, blue, yellow, mint = colors('F3CC91','B27A49','EC7666','649FCF','FFBE38','60C59D')
paint = [red, yellow, mint, blue]
with counter(-1.93,1.93,-45,3):
    till(3,wood,milk,oak,'B27A49')

    with at(.63,0,.87,turn=90,tilt=90):
        for i in range(4): disc(.14,.044,paint[i],i*.4-.6,.09*sin(3*i),seg=14)

for i,(x,y,a) in enumerate([(-3.8,-3.36,74),(-3.8,-1.46,85),(.96,3.73,10)]):
    with at(x,y,turn=a):
        for s in (-1,1):
            tube([(s*.69,0,.0134),(s*.22,0,2.68)],.077,oak)
        tube([(0,.5,.015),(0,0,2.65)],.08,oak)
        box(1.79,.42,.13,wood,y=-.12,z=.75)
        box(1.62,.13,1.49,milk,y=-.14,z=.88)
        with at(0,-.205,1.59,tilt=90):
            for j,(u,v,r) in enumerate([(-.24,.16,.33),(.21,-.13,.31),(.42,.38,.13),(-.32,-.36,.12)]):
                disc(r,.035,paint[(i+j)%4],u,v,e=.012,seg=13)

with at(3.12,3.56,turn=6):
    for s in (-1,1):
        for t in (-1,1):
            tube([(s*1.035,t*.65,.0182),(s*1.035,0,2.99)],.085,oak)
    for i in range(3):
        box(2.12,1.19-i*.19,.14,wood,z=.24+i*.92)
        for j in range(2):
            with at(j-.5,0,.38+i*.92,turn=12):
                low(.87,paint[(2*i+j)%4])

with at(1.04,-2.31,turn=14):
    for x,y in ((-1.6,0),(1.34,.69),(1.25,-.78)):
        disc(.15,.76,oak,x,y)
    with at(z=.86,tilt=90):
        slab([(u,-v) for u,v in smooth([(-2.53,0),(-2,1.22),(-.4,1.81),(1.44,1.53),(2.48,.54),
                     (2.33,-.72),(1.04,-1.66),(.42,-1.5),(-.12,-.5),
                     (-.85,-1.5),(-2.2,-1.1)],4)][::-1],.22,wood,.07)
    disc(.27,.03,oak,-.62,-.3,1.08-.11,e=.01)
    disc(.2,.035,mat('6E4C31'),-.62,-.3,1.08-.11,e=.01)
    for i,(x,y) in enumerate([(-1.69,-.49),(-1.19,.72),(.16,1),(1.58,.47),(1.34,-.78)]):
        disc(.62,.05,paint[i%4],x,y,.97,e=.02)
        with at(x,y,1.02,turn=10*i-8): low(1.21,paint[i%4])
sign(rr(2,1.21,.24),oak,milk,oak,spot=(-3.69,.18,0))
finish('canvas',30000)
