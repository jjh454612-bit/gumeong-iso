import sys
from pathlib import Path
from random import Random
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *
from shop_cafe import chair, round_table, mug

big(39.4, 18.2, -8, 1)
pink, blue, gold, milk, wood, dark, rail, sky, rose = [
    mat(c, MATTE) for c in ('F79B8A','87CFE4','FFD36A','FFEAC6','DBA16B',
                            '52627B','888390','B7E2ED','DF706D')]
colors = pink, gold, blue
rng = Random(1223)


def pad(w,d,h,c,x=0,y=0,z=0,r=.08):
    e = min(r*.66, h*.4)
    loft([(z,w-e,d-e,r-e/2,x,y),(z+e,w,d,r,x,y),
          (z+h-e,w,d,r,x,y),(z+h,w-e,d-e,r-e/2,x,y)], c, 1)


def fence(x,y,length,n,turn=0,h=1.08):
    with at(x,y,turn=turn):
        for i in range(n):
            box(length/n-.01,.48,h,colors[i%3],.19,.16,
                x=length*((i+.5)/n-.5),seg=2)


fence(0,-8.77,38.16,18)
for x in (-19.33,19.33):
    fence(x,0,18,9,90)
fence(-15.8,8.77,6.56,3)
fence(7.8,8.77,22.56,11)
fence(-.1,-2.55,5.7,3,h=.78)
fence(-10.3,-6.65,3.72,2,90,.82)

cloud = [(0,1.12),(-.64,.74),(-1.18,.76),(-1.5,.4),(-1.9,.15),
         (-1.94,-.42),(-1.5,-.81),(0,-.83)]
sign(smooth(cloud+[(-x,z) for x,z in cloud[-2:0:-1]],3),blue,milk,pink)

with counter(-14,3.75,turn=0,length=4.9):
    box(1.35,4.9,.2,wood,.32,.06)
    box(1.3,4.86,1.35,pink,.32,.05,z=.2)
    counter_top(milk,r=.32,ret=False)
    with at(-.12,.85,COUNTER_H): register('798595')
    with at(.33,-1.46,COUNTER_H): reader('DC9B56')

with at(-15.94,7.91):
    pad(5.68,.1,2.18,wood,y=.46)
    for i in range(4):
        pad(5.68,.96,.11,milk,z=i*.69)
    for i in range(7):
        for j in range(3):
            pad(.1,.94,.58,milk,x=(i-3)*.93,z=.11+j*.69)
    for i in range(6):
        for j in range(3):
            c=colors[(i+j)%3]
            for s in (-1,1):
                with at((i-2.5)*.93+s*.18,-.1,j*.69+.11):
                    pad(.31,.61,.09,milk)
                    pad(.31,.6,.21,c,z=.09,r=.14)
                    pad(.31,.3,.12,c,y=.14,z=.3)

for i,(x,y,a) in enumerate([(-8.95,2.09,15),(-4.66,2.09,-12),(-1.85,5.65,67)]):
    with at(x,y,turn=a,size=1.16):
        round_table(.89,colors[i],wood)
        with at(.28,.08,1): mug(milk)
        for s in (-1,1):
            with at(y=s*1.28,turn=90-90*s):
                chair(colors[(i+s)%3],wood)

# Castle
box(18.45,8.65,.12,sky,1.55,.05,9.52,3.79,seg=6)


def arch(w,h,c,trim):
    p=[(-w/2,0),(w/2,0)]+[(w/2*cos(i*pi/10),h-w/2+w/2*sin(i*pi/10)) for i in range(11)]
    slab(p,.14,c,.02)
    tube([(x,-.08,z) for x,z in p[1:]+p[:1]],.095,trim,7)


def tower(x,h,c,flag):
    with at(x,5.55,.12):
        disc(1.29,h,milk,seg=28)
        disc(1.44,.42,c,e=.09)
        disc(1.4,.2,wood,z=2.65)
        for a in (0,90):
            with at(turn=a):
                if not (x==16.85 and a==0):
                    with at(y=-1.27,z=3.24): arch(.91,1.23,dark,c)
                if a==0:
                    with at(y=-1.27,z=.04): arch(1.23,2.03,wood,c)
                else:
                    for j in range(3):
                        with at(turn=29*j-32):
                            pad(.5,.12,.26,colors[j],y=-1.28,z=.7+.48*j)
        disc(1.54,.43,gold,z=h-.13,e=.085)
        for i in range(10):
            with at(turn=i*36):
                pad(.5,.35,.34,gold,y=1.34,z=h+.3)
        lathe([(1.25,h+.3),(1.25,h+.42),(.15,h+1.96),(.04,h+2)],c,24)
        tube([(0,0,h+1.9),(0,0,h+2.9)],.055,wood)
        ball(.12,gold,z=h+2.91,seg=8)
        slab([(0,h+2.79),(.56,h+2.74),(1.09,h+2.84),(.72,h+2.38),(0,h+2.29)],.087,flag)


for args in [(2.1,5.45,pink,blue),(6.65,4.88,blue,pink),
             (12.36,5.88,pink,blue),(16.85,5,blue,gold)]:
    tower(*args)

# Arched walkway and rails
with at(9.505,5.55,.12):
    def crown(x): return 3.48-.16*x*x
    xs=[i*.2 for i in range(-10,11)]
    skin([[(x,y,crown(x)+z) for y,z in [(-.94,0),(.94,0),(.94,-.36),(-.94,-.36)]] for x in xs],pink)
    for s in (-1,1):
        tube([(x,s*.9,crown(x)+1) for x in xs],.11,wood)
        for x in xs[2:-2:2]:
            tube([(x,s*.9,crown(x)+z) for z in (0,1)],.068,gold)
for x in (4.375,14.605):
    box(2.82,2.3,.38,gold,x=x,y=5.55,z=2.59,e=.01)
    box(2.8,.28,.68,pink,x=x,y=6.52,z=2.97)
    with at(x,5.55,.12):
        opening=[(-1.24,0),(-1.24,2.47),(1.24,2.47),(1.24,0),(.93,0)]
        opening += [(.93*cos(i*pi/12),1.25+.93*sin(i*pi/12)) for i in range(13)]
        slab(opening+[(-.93,0)],1.55,milk,.05)
        tube([(u,-.78,v) for u,v in opening[5:]],.085,pink)
        for s in (-1,1):
            tube([(.93*s,-.78,0),(.93*s,-.78,1.25)],.085,pink)
        if x>10:
            for i in range(5):
                pad(.45,.27,.38,pink,x=(i-2)*.49,y=-1,z=2.85)

with at(4.375,0):
    path=flow([(4.4,2.97),(3.7,2.82),(1.45,.69),(.76,.4),(-.24,.30)],5)
    for x,w,h,c in [(0,1.64,.18,milk),(-.99,.34,.64,pink),(.99,.34,.64,pink)]:
        skin([[(x+u,y,z+v+h/2-.18) for u,v in rr(w,h,.085,2)] for y,z in path],c)

# Hollow spiral chute
path=[Vector(p) for p in flow([(16.85,4.53,3.91),(16.85,3,3.82),(15.8,1.78,3.37),
    (14.06,1.28,2.82),(13.18,.05,2.28),(13.4,-1.23,2.18),(14.42,-2.4,2.13)],5)]


def ring(i,r):
    p=path[i]
    t=(path[min(i+1,30)]-path[max(i-1,0)]).normalized()
    u=t.cross(Vector((0,0,1))).normalized()
    v=t.cross(u)
    return [p+r*(u*cos(k*pi/10)+v*sin(k*pi/10)) for k in range(20)]


for i in range(0,30,5):
    skin([ring(j,.9) for j in range(i,i+6)],(gold,blue)[i//5%2],False)
    tube(ring(i,.91),.055,milk,6,True)
inner=len(bm.faces)
skin([ring(j,.78) for j in range(31)],wood,False)
bm.faces.ensure_lookup_table()
bmesh.ops.reverse_faces(bm,faces=bm.faces[inner:])      # 안쪽에서 보이는 면 (게임은 뒷면을 그리지 않는다)
tube(ring(30,.84),.091,blue,8,True)

with at(13.45,-4.26):
    box(9.2,6.02,.58,blue,1.43,.09,seg=6)
    # Segmented padded rim
    rings=[rr(9.92+2*d,6.74+2*d,1.94+d,8) for d in (-.34,.34)]
    for i in range(36):
        j=(i+1)%36
        n=4 if i%9==8 else 1
        for k in range(n):
            rows=[]
            for f in (k/n,(k+1)/n):
                a,b=[Vector(row[i]).lerp(Vector(row[j]),f) for row in rings]
                rows.append([(*(a.lerp(b,u/.68+.5)),v+.57) for u,v in rr(.68,1.14,.16,2)])
            skin(rows,colors[(i//9+i%9//4+k)%3],False)
    for j in range(-6,7):
        for i in range(-9,10):
            x,y=.49*i+.245*(j%2),.437*j
            if max(abs(x)-3.02,0)**2+max(abs(y)-1.43,0)**2>1.35**2: continue
            h=rng.uniform(.20,.32)
            lathe([(.2,.58),(.25,.58+h),(.216,.58+h+.125),(.125,.58+h+.216),(.01,.58+h+.25)],
                  rng.choice((*colors,milk,rose)),8,x,y)
    for i in range(3):
        pad(.47,2.12,.36*(i+1),[pink,milk,gold][i],-6.475+i*.47,0,r=.12)

# Play blocks
with at(.22,-5.68):
    for i in range(4):
        for j in range(2):
            box(2.15,2.31,.15,colors[(i+j)%3],.16,.06,(i-1.5)*2.16,(j-.5)*2.32,seg=2)
    with at(-1.62,.54,.15):
        for s in (-1,1):
            pad(.92,1,1.08,pink,s*.88)
        pad(2.72,1,.56,blue,z=1.08)
        pad(1.48,1,.78,gold,z=1.64)
        slab([(-.83,2.42),(.83,2.42),(0,3.18)],1.03,pink)
    for i,(x,y) in enumerate([(1.08,.74),(2.94,1),(-3.38,-1.01),(.27,-1.4),(2,-1.15)]):
        with at(x,y,.15,turn=i*25):
            pad(.94,.94,.9,colors[(i+1)%3])
            if i<3: disc(.41,.75,colors[i],z=.9,seg=12)
    ball(.52,blue,3.48,-.95,.67)

with at(-7.1,-5.55):
    for i in range(8):
        with at(turn=i*45):
            tube([(2,0,0),(2,0,.63)],.12,wood)
            skin([[(r*cos(a),r*sin(a),z+.8) for r,z in rr(.66,.43,.15,2,x=2.05)]
                  for a in [j*pi/32 for j in range(9)]],colors[i%3])
    disc(1.8,.16,dark,z=.69,seg=40)

# Capsule track
with at(-14.81,-5.06):
    for r in (1.6,2.22):
        tube([(x,y,.145) for x,y in rr(3.6+2*r,2*r,r,16)],.071,rail,7,True)
    for s in (-1,1):
        for i in range(12):
            with at(1.8*s,turn=i*15-82.5):
                pad(.83,.22,.08,wood,x=s*1.91,r=.03)
        for i in range(7):
            pad(.22,1,.08,wood,x=(i-3)*.54,y=s*1.91,r=.03)
    tube([(-1.59,-1.91,.71),(1.59,-1.91,.71)],.085,wood)
    for i,c in enumerate((pink,blue,pink)):
        with at((1-i)*1.59,-1.91,.216):
            pad(1.49,.96,.2,c,z=.4)
            for s in (-1,1):
                for t in (-1,1):
                    with at(.48*s,.475*t,.27,tilt=-90*t):
                        disc(.27,.15,gold,z=-.075,seg=10)
                        disc(.12,.05,wood,z=.075,seg=8)
            if i:
                for s in (-1,1):
                    pad(.14,1,.79,c,x=.67*s,z=.6)
                    pad(1.2,.15,.53,c,y=.42*s,z=.6)
                ball(.36,colors[i-1],z=.96,seg=8)
            else:
                with at(.08,0,.99,lean=90):
                    disc(.39,.89,blue,seg=16)
                    disc(.32,.09,gold,z=.89,seg=12)
                pad(.8,1,1.35,pink,x=-.38,z=.6)
                for s in (-1,1):
                    pad(.5,.04,.62,sky,x=-.38,y=s*.5,z=1.13)
                pad(1.06,1.23,.19,gold,x=-.38,z=1.95)
                lathe([(.12,1.35),(.14,1.61),(.24,1.78),(.23,1.85)],blue,12,.64)

finish('kidscafe',limit=82000,floor=lambda: big_floor(mat('EED4AB'),[mat('FFF0D8')],13,gap=.018))

