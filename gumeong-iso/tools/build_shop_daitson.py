import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_tech import *

purple,lilac = mat('7141AC',MATTE),mat('B78BD7',MATTE)
sign(rr(2,1.13,.41),silver,purple,lilac)

with counter(-2.1,-1.4,0,3.34):
    desk(purple,silver,lilac,3.34)
for i,(x,y,r) in enumerate([(-3.25,3.43,1.12),(-1.09,2.59,.94),(.91,1.75,.77),(2.67,1.04,.61)]):
    with at(x,y,turn=39): ring_fan(r,purple if i%2==0 else lilac)

with at(.44,-3.32,turn=20):
    box(2,1.22,.22,silver,.32,.09)
    for s,c in [(-1,purple),(1,lilac)]:
        with at(s*.49,0,.22): vacuum(c)
for x,y,h,c in [(2.73,-3.49,.54,purple),(3.02,-2.16,.98,lilac)]:
    with at(x,y,turn=54):
        disc(.57,h,silver,e=.1)
        disc(.51,.08,c,z=h)
        with at(z=h+.08): dryer(c)

finish('daitson',floor=lambda:floor(purple,[lilac,mat('D6B9E8')]))
