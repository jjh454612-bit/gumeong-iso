import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_tech import *

orange,wood,honey = [mat(c,MATTE) for c in ('FF751E','B77547','EFB878')]
sign(rr(2,1.23,.32),orange,white,orange)
with counter(-2.1,-2.22,0,3.32):
    desk(orange,white,wood,3.32)

for i in range(3):
    with at(-2.57+i*2.62,3.89,turn=8):
        box(2.08,.66,.11,wood,.14)
        with at(z=.11): scooter(orange)

def stall(x,y,h,t):
    with at(x,y,turn=t):
        for s in (-1,1):
            box(.31,1.15,h-.19,wood,.08,x=s*.93,seg=1)
        box(2.65,1.42,.17,orange,.12,z=h-.23)
        for j in range(4):
            box(2.77,.37,.14,honey,.06,y=(j-1.5)*.39,z=h-.14,seg=1)

stall(-2.91,1.78,1.12,4)
stall(1.52,.2,.81,-8)
stall(1.63,-3.37,.58,9)
with at(-2.91,1.78,1.12,turn=4):
    for s,c in [(-1,white),(1,orange)]:
        with at(s*.65,0,turn=23): cooker(c)
with at(1.52,.2,.81,turn=-8):
    for s,c in [(-1,orange),(1,glass)]:
        with at(s*.66,0,turn=53): fan(c)
with at(1.63,-3.37,.58,turn=9):
    for i,c in enumerate((orange,white,glass,orange)):
        with at((i-1.5)*.62,0,turn=12): battery(c)

finish('saomi')
