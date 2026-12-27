import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_cosmetics import *

plum, wine, velvet, tint = map(mat,('502038','792745','AE395C','DB3D60'))
copper = mat('ECAB91',METAL)
lip = smooth([(-1.1,0),(-.48,.54),(0,.42),(.48,.54),(1.1,0),
              (.55,-.42),(0,-.53),(-.55,-.42)],5)
with counter(-2.16,1.4,0,2.88):
    desk(2.88,plum,copper,wine,'DE978B')
    with at(.68,0,.78,turn=90): slab(lip,.09,velvet)

with at(2.04,1.44):
    t = stage(1.87,plum,copper,wine)
    with at(z=t,turn=41,size=3.04), hero():
        lipstick(wine,copper,tint)
        for j in range(7):
            tube([(.25*cos(a),.25*sin(a),.08+.38*i/12)
                  for i in range(13) for a in (2*pi*j/7+i*.076,)],.012,copper,6)

with at(-3.04,-2.51,turn=61):
    for x in (-1.1,1.1):
        for y in (-.41,.41): disc(.095,.26,copper,x,y)
    box(2.92,1.36,.41,plum,.64,.16,z=.22)
    with at(0,.46,1.16): slab([(x*1.42,z*1.83) for x,z in lip],.47,wine,.2)
    with at(0,-.16,.73,tilt=-90): slab([(x*1.32,z*1.1) for x,z in lip],.35,velvet,.16)
with at(1.72,-3.44,turn=17):
    vanity(plum,wine,copper,tint)

def wall():
    bounded(lambda: back_wall(plum,copper,wine))
    wall_sign(lip,copper,velvet,size=1.52)

finish('lips',30000,floor=tiles(plum,[wine],5,copper),wall=wall)
