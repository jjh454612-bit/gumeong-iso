import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_tech import *

navy,blue,skin_tone = [mat(c,MATTE) for c in ('233363','485E8B','F5B587')]
sign(rr(2,1.23,.52,5),cream,navy,blue)
with counter(-1.54,2.11,-90,3.25):
    desk(navy,blue,cream,3.25)

with at(-.89,-.91,turn=44):
    disc(.93,.21,navy)
    disc(.86,.36,blue,z=.21)
    disc(.8,.08,cream,z=.57)
    lathe([(.64,.65),(.56,1.15),(.74,1.72)],skin_tone)
    ball(1.03,skin_tone,z=2.07,flat=1.03,seg=24)
    for i,h in enumerate((3.63,4.06,4.25,4.02)):
        x=(i-1.5)*.49
        with at(x,.08,2.45,lean=x*14):
            disc(.255,h-2.45,skin_tone,e=.24,seg=16)
    with at(.69,-.32,1.98,lean=32):
        disc(.34,1.41,skin_tone,e=.32,seg=16)
    with at(0,-.91,2.53,size=1.25,tilt=-14,lean=-9): game(cream)
    with at(-1.03,-.08,2.87,size=.86): headphones(navy)
    tube([(1.07,-.55,2.77),(.95,-.32,3.28),(1.25,-.18,3.31),(1.69,-.55,2.77)],.04,cream)
    with at(1.39,-.55,2.24,size=.84): camera(blue)

# 손을 둘러싼 두 원호
for x,y,t,items in [(-.89,-.31,0,(game,camera,headphones)),(-.06,-.16,95,(camera,game,headphones))]:
    with at(x,y,turn=t):
        for z,h,r,c in [(0,.65,.5,navy),(.13,.05,.52,cream),(.65,.12,.6,blue)]:
            rows=[]
            for i in range(23):
                a=radians(-32+64*i/22)
                rows.append([(d*sin(a),-d*cos(a),v) for d,v in
                    [(3.57-r,z),(3.57+r,z),(3.57+r,z+h),(3.57-r,z+h)]])
            skin(rows,c)
        for i,item in enumerate(items):
            with at(turn=(i-1)*21), at(0,-3.57,.77,turn=26 if t==0 else -25,size=.78):
                item(cream)
finish('son')
