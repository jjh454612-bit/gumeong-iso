import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *

pink,rose,mint,milk,wafer,cocoa = [mat(c,MATTE) for c in
    ('FFACC0','DE647E','82DCC4','FFF3D6','E7A25F','97503C')]
gold=mat('EAB557',METAL)

def cone(h,r):
    lathe([(.2,0),(.22,.04),(r,h-.18),(r+.04,h-.16),(r+.04,h),(r,h+.02)],wafer,28)
    for s in (-1,1):
        for i in range(10):
            pts=[]
            for j in range(12):
                k=j/11
                a=i*pi/5+s*k
                d=.22+(r-.22)*k
                pts.append((d*cos(a),d*sin(a),.04+(h-.22)*k))
            tube(pts,.021,milk,5)

with at(1.7,2.52):
    h=stage(1.52,pink,gold,milk)
    with hero(), at(z=h):
        disc(.49,.13,gold)
        with at(z=.13): cone(1.7,.81)
        for i,(r,z) in enumerate([(1,2.05),(.87,2.56),(.66,3.03),(.4,3.42)]):
            ball(r,milk,(.06 if i%2 else -.06),0,z,28,.56 if i<3 else .91)

        lathe([(.29,3.56),(.24,3.8),(.12,3.99),(.018,4.1)],milk)

with counter(-2.12,1.58,0,2.85):
    box(1.35,2.85,1.55,pink,.48,.1)
    box(1.38,2.88,.12,gold,.48,z=.1)
    counter_top(milk,r=.48,ret=False,length=2.85)
    with at(0,-.68,COUNTER_H): register('D87891')
    with at(.22,.73,COUNTER_H): reader('80CBBF')

with at(-3.51,-2.54,turn=90): sofa(2.6,pink,gold,milk)
with at(-1.9,-2.58):
    cone(.95,.52)
    disc(.66,.13,milk,z=.96)
for y in (-3.78,-1.38):
    disc(.3,.54,gold,-1.9,y)
    disc(.42,.22,mint,-1.9,y,.54,e=.1)

# 원호를 따라 통과 진열장 테두리를 같은 각도로 배치
with at(.64,.02,turn=25):
    def sector(inner,outer,z,h,color):
        rows=[]
        for i in range(33):
            a=radians(-34+68*i/32)
            rows.append([(r*sin(a),-r*cos(a),v) for r,v in
                [(inner,z),(outer,z),(outer,z+h),(inner,z+h)]])
        skin(rows,color)
    sector(2.74,4,0,1.19,pink)
    sector(2.71,4.03,.12,.09,gold)
    sector(2.67,4.07,1.19,.15,milk)
    for i in range(9):
        with at(turn=(i-4)*7.4):
            with at(0,-4.01,1.16):
                slab([(-.23,0),(0,-.38),(.23,0)],.06,mint if i%2 else milk,.015)
    for i,c in enumerate((mint,pink,cocoa,milk,rose,mint)):
        with at(turn=(i-2.5)*11):
            box(.53,1.18,.1,gold,.15,y=-3.37,z=1.34)
            box(.46,1.09,.16,c,.14,y=-3.37,z=1.43)

def wall():
    back_wall(pink,gold,mint)
    wall_sign(rr(2.15,1.15,.56,6),gold,milk)

finish('samsibi',floor=lambda:floor(pink,[milk,mint],6,gold),wall=wall)
