import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *

sky, rim, snow, ice, bean, cake = [mat(c, MATTE) for c in
    ('83C5EB','438CBC','FFFCF6','CAECFF','873F39','FFE0AB')]
sign(rr(2,1.2,.55,5), rim, snow, sky)

with at(-2.55,2.65):
    disc(.72,.19,rim)
    lathe([(.54,.18),(.95,.4),(1.22,.82),(1.35,1.25),(1.32,1.33),(1.19,1.34)],sky,32)
    disc(1.37,.14,ice,z=1.24,seg=32)
    ball(1.22,snow,z=1.38,seg=24,flat=1.05)
    for n,r,z in [(14,.99,1.58),(11,.72,1.99)]:
        for i in range(n):
            a=i*2*pi/n
            ball(.34,ice if n==14 else snow,r*cos(a),r*sin(a),z+.05*sin(5*a))
    ball(.82,bean,z=2.39,flat=.46,seg=20)
    for n,r,z in [(16,.82,2.27),(13,.63,2.55),(8,.38,2.72)]:
        for i in range(n):
            a=i*2*pi/n
            ball(.175,bean,r*cos(a),r*sin(a),z+.07*sin(5*a),10,.85)
    for x,y,t in [(-.23,-.18,10),(.23,-.11,28),(0,.27,-12)]:
        with at(x,y,2.78,turn=t): box(.42,.39,.33,cake,.14,.11)

with counter(-2,-1.95,0,3.6):
    box(1.33,3.6,1.55,sky,.34,.08)
    box(1.4,3.67,.15,rim,.36,z=.12)
    counter_top(snow,r=.36,ret=False,length=3.6)
    with at(-.1,-1,COUNTER_H): register('508DB5')
    with at(0,1,COUNTER_H,turn=90):
        box(1,.85,.15,rim,.2)
        box(.82,.26,.94,sky,.12,y=.27,z=.13)
        lathe([(.21,.15),(.36,.42),(.33,.48)],ice)
        disc(.47,.41,sky,z=.82)
        disc(.37,.24,snow,z=1.23)
        tube([(0,0,1.47),(0,0,1.61),(.42,0,1.61)],.055,rim)
        ball(.11,rim,.42,0,1.61)

for x,y,t in [(2.22,2.32,9),(1.88,-2.3,95)]:
    with at(x,y,turn=t):
        loft([(0,1.3,1.29,.21),(.17,1.46,1.4,.18),(.95,1.12,1.08,.24)],sky,1)
        box(1.72,1.65,.31,ice,.29,.085,z=.95,seg=1)
        lathe([(.13,1.26),(.28,1.48),(.25,1.51)],rim)
        ball(.24,snow,z=1.5,flat=.72)
        ball(.13,bean,z=1.65,flat=.55)
        for s in (-1,1):
            with at(s*1.42,0,turn=-90*s):
                box(.86,.86,.64,ice,.14,.09)
                box(.84,.22,.67,sky,.1,.08,y=.31,z=.63)
finish('bingsu')
