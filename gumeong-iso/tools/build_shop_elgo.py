import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_tech import *

plum,blush,ivory = [mat(c,MATTE) for c in ('963955','E4A596','FFF0D5')]
half=[(0,-.67),(.69,-.61),(1.06,-.39),(1.1,.02),(.94,.31),(.88,.83),(.49,.55),(0,.61)]
sign(smooth(half+[(-x,z) for x,z in half[-2:0:-1]],4),plum,ivory,plum)
with counter(-2.12,-1.88,0,3.28):
    desk(ivory,plum,blush,3.28)

for x,c,t in [(-1.21,ivory,plum),(.55,plum,ivory)]:
    with at(x,3.35,turn=10,size=.88 if x>0 else 1): fridge(c,t)
for x,c,t in [(.65,ivory,plum),(2.45,blush,ivory)]:
    with at(x,-3.22,turn=8):
        washer(c,t)
        ears(1.53,1.75,c)

def tower(h):
    disc(1,.17,plum)
    disc(.28,h-.17,blush,z=.17)
    for i in range(1,int((h-.2)/.19)):
        disc(.3,.052,ivory,z=.17+i*.19,seg=16)
    disc(1.03,.19,plum,z=h)
    disc(.93,.065,ivory,z=h+.19)

with at(-3.29,2.78,turn=34):
    tower(1.89)
    with at(z=2.145): tv(plum)
with at(2.78,-.01,turn=46):
    tower(.75)
    with at(z=1.005,size=1.04): cooker(blush)

finish('elgo',floor=lambda:floor(plum,[ivory,mat('F7D7C3')]))
