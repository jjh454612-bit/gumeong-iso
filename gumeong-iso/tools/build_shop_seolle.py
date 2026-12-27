import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_cosmetics import *

rose, blush, blue, ice, berry = map(mat,('F58EAA','FFD1D3','8EC9DF','D8F3FA','E24069'))
half = [(0,-1.54),(1.52,-.11),(1.65,.79),(1.07,1.36),(.45,1.29),(0,.91)]
heart = smooth(half+[(-x,y) for x,y in half[-2:0:-1]],5)
drop = smooth([(0,-1.6),(1.12,-1.1),(1.28,-.13),(.91,.91),(0,2.13),
               (-.91,.91),(-1.28,-.13),(-1.12,-1.1)],4)
with counter(2.53,2.21,-90,3):
    desk(3,blush,blue,blush,'E18399')
    with at(.675,0,.83,turn=90,size=.34): slab(heart,.24,rose)

with at(.75,-1.47,turn=19):
    for z,h,c,k in ((.48,.96,rose,.96),(1.04,.16,ice,1),(.11,.13,ice,.97)):
        with at(z=z,tilt=-90): slab([(x*k,y*k) for x,y in heart],h,c,.065)
    for s in (-1,1):
        disc(.59,.27,blush,s*.8,.54,1.12)
        with at(s*.8,.54,1.39,size=1.04): perfume(blue,rose,blush)
        with at(s*.7,-.36,1.12,size=.83): lipstick(blue,blush,berry)
    with at(0,-.72,1.12,size=.87): cream(ice,rose,blue)

with at(-2.91,1.37,turn=51):
    with at(0,.55,1.75): slab(drop,.26,blue,.09)
    box(2.4,1.27,.43,blue,.57,.14)
    for i,z in enumerate((.43,1.73,3.03)):
        w = 2.58 if i<2 else 1.42
        box(w,1.24,.19,ice,.55,.07,z=z)
        for k in ((-1,0,1) if i<2 else (0,)):
            with at(.79*k,-.05,z+.19,size=.8):
                (squeeze,cream,lipstick)[(k+i)%3](blush,rose,berry)

sign([(x*.61,y*.53+.06) for x,y in heart],rose,blush,rose,spot=(-3.6,-2.53,0))
finish('seolle',30000,floor=tiles(blush,[ice,blush],6))
