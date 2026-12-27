import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_cosmetics import *

mint, lemon, milk, pink, red = map(mat,('91DAC0','FFE27C','FFFCF1','F79BB0','DF4762'))
with counter(-2.48,.52,-45,2.85):
    desk(2.85,lemon,mint,lemon,'60B79C')

cloud = smooth([(-1.32,-.22),(-1.19,.22),(-.88,.32),(-.63,.67),
                (-.32,.64),(.07,.97),(.55,.81),(.76,.49),(1.15,.36),
                (1.32,-.14),(1.09,-.46),(-1.04,-.46)],3)
sign([(x*.85,z) for x,z in cloud],mint,milk,mint)
for j,x in enumerate((-.79,2.42)):
    c = (lemon,mint)[j]
    with at(x,3.61):
        box(2.6,.96,.4,c,.45,.13)
        box(2.58,.21,2.84,c,.1,y=.56)
        with at(0,.55,2.8): slab(cloud,.26,c,.09)
        for i,z in enumerate((.4,1.75)):
            box(2.7,1.17,.21,milk,.52,.09,z=z,seg=5)
            for k in range(5):
                ball(.31,milk,(k-2)*.49,-.35,z+.025,10,.59)
            for k in (-1,0,1):
                with at(.82*k,-.05,z+.21,size=.78,turn=25):
                    (cream,squeeze,lipstick,perfume)[(k+i+j+1)%4](milk if i else c,pink if k<=0 else lemon,red if k>0 else mint)

for x,y,a in ((2.12,.42,18),(-1.35,-2.88,43)):
    with at(x,y,turn=a):
        vanity(lemon,mint,pink,red)
        with at(0,-1.28):
            disc(.44,.12,mint)
            disc(.14,.51,lemon,z=.12)
            disc(.5,.25,pink,z=.63,e=.11)
finish('echwi',30000)
