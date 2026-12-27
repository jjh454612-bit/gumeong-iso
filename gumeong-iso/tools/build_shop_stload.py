import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_cosmetics import *

ink, white, lilac = map(mat,('40416F','F8F8FF','D1D1E7'))
with counter(-2.15,0,0,3.25):
    desk(3.25,white,ink,white,'40416F')
sign([(cos(i*pi/16),.77*sin(i*pi/16)) for i in range(32)],ink,white,ink)
for s in (-1,1):
    with at(.33,s*3.59):
        for x in (-2.1,2.1):
            box(1.03,1.14,.9,white,.48,x=x)
            box(1.1,1.21,.14,ink,.51,x=x)
        box(5.74,1.32,.12,ink,.62,z=.9)
        box(5.8,1.38,.18,white,.65,z=1.02)
        products = (brushes,compact,cream,squeeze,lipstick,perfume)
        for i,item in enumerate(products if s>0 else products[::-1]):
            with at((i-2.5)*.94,0,1.2,turn=32,size=.97):
                item(lilac if i%2 else white,ink,ink)
# 원형 입구 하단은 걷는 자리를 비운다.
for s in (-1,1):
    disc(.38,.16,ink,4,s*1.72)
    tube([(4,s*1.72,.12),(4,s*1.72,.86)],.19,ink)
angles=[radians(-37+254*i/80) for i in range(81)]
path=[(4,2.15*cos(a),2.12+2.15*sin(a)) for a in angles]
tube(path,.235,lilac,14)
tube([(4.2,y,z) for _,y,z in path],.066,ink,8)
for i in range(0,72,8):
    tube(path[i:i+7],.25,ink,14)
finish('stload',30000,floor=tiles(ink,[white,lilac],6))
