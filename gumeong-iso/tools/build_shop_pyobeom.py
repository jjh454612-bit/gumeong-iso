import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_shoes import *

stone, moss, bark, wood, leaf, fern, earth = colors('B1A687','858758','865438','D9A369','528239','95B749','C49762')
coral, sky, sun = colors('EB7661','558BB7','F4B540')
with counter(-2,-1.57,18,3):
    till(3,stone,wood,moss,'486438')

def plant(x,y,h):
    with at(x,y):
        disc(.39,.28,moss)
        for i in range(9):
            with at(turn=i*137):
                k=h*(.57+.2*(i%3))
                tube([(0,0,.2),(.18,0,k*.69),(.47,0,k),(.76,0,k*.96),(.96,0,k*.71)],
                     [.055,.14,.23,.16,.012],leaf if i%2 else fern,7)

plant(-2.95,1.57,2.25)
plant(-.98,3.41,2.73)
plant(3.48,1.08,2.07)
for i,(x,y,r,h,c) in enumerate([(-.16,1.43,.89,.81,coral),(1.87,.52,.84,.54,leaf),
    (1.43,2.27,.79,1.36,sun),(3.33,3.21,1.07,2.82,bark),(.74,3.74,.69,1.94,sky)]):
    with at(x,y,turn=20):
        lathe([(.76*r,0),(.97*r,.19),(.88*r,h*.51),(.97*r,h-.21),(.72*r,h)],stone,8)
        disc(.82*r,.16,moss,z=h-.13,e=.07,seg=9)
        if i in (2,3):
            for j in range(5):
                with at(turn=j*34-56,tilt=0):
                    ball(.126,bark,0,-.89*r,h*.46+.14*(-1)**j,8)
        with at(z=h+.03): chunky(1.91 if i==3 else 1.27,c)
with at(1.6,-3.58,.51,lean=90):
    disc(.51,3.54,bark,z=-1.77,e=.08,seg=16)
    for z in (-1.8,1.76): disc(.414,.04,wood,z=z)
    for r in (.15,.3):
        tube([(r*cos(i*pi/10),r*sin(i*pi/10),1.8) for i in range(20)],.018,bark,6,True)
    tube([(-.25,0,-.54),(-.54,.15,-.48),(-.65,.17,-.33)],.12,bark)
for x,y in ((-1.2,1.57),(3.78,-.09),(-2.76,1.02),(.01,2.86)):
    for j in range(5):
        with at(x,y,turn=j*72):
            tube([(0,0,0.02),(.09,0,.22),(.22,0,.38)], [.04,.075,.006],fern,6)
sign(rr(2,1.22,.16),bark,wood,bark)
finish('pyobeom',30000,floor=lambda: bounded(lambda: floor(earth,[moss,mat('919655')],5,gap=.006)))
