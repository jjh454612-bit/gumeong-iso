import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *

coral, cream, blush = mat('F2988A'), mat('FFF6E6'), mat('FBCBB4')
rose, stick = mat('DC776B'), mat('F7DCC4')

with lowered():
    staff(0, 0, -45)
    sweep = [radians(172 + 286*i/48) for i in range(49)]
    def band(inner, outer, z, h, color):
        e = min(.04, h/3)
        profile = [(inner+e,z), (outer-e,z), (outer,z+e), (outer,z+h-e),
                   (outer-e,z+h), (inner+e,z+h), (inner,z+h-e), (inner,z+e)]
        skin([[(r*cos(a), r*sin(a), height) for r,height in profile]
              for a in sweep], color)

    band(1.14, 1.88, 0, 1.56, coral)
    band(1.13, 1.89, .18, .1, cream)
    band(1.1, 1.95, 1.55, COUNTER_H-1.55, cream)
    for i in range(24):
        with at(turn=172 + (i+.5)*286/24), at(1.875, 0, 1.407, turn=90):
            slab(rr(.386, .46, .19, 3), .055, cream if i%2 else blush, .018)
    with at(turn=-90), at(1.5, 0, COUNTER_H, size=.84): register('EF8070', 'C65449')
    with at(1.55, 0, COUNTER_H): reader('EF8070')


def mini(c):
    loft([(0,.66,.33,.075), (.05,.78,.42,.1), (.42,.69,.31,.09),
          (.49,.57,.22,.065)], c, 2)
    for y in (-.09,.09):
        tube(arc(.36,.26,7,y,.44), .032, rose if c == coral else stick, 5)
    clasp(stick, -.18, .33)


def stand(level, color):
    disc(.57, .14, color, seg=16)
    tube([(0,0,.1), (0,0,level+2.64)], .071, stick, 10)
    for i in range(3):
        z = level+i*.98
        r = .93-.027*i
        lathe([(r-.055,z-.14),(r,z-.095),(r,z-.04),(r-.045,z)], color, 20)
        for s in (-1,1):
            with at(0, s*.48, z, turn=90 if not i else (100 if s > 0 else 65)):
                c = cream if (i == 1) == (color == coral) else coral
                if i:
                    pouch(.75, c if i==1 else (cream if s>0 else coral), stick, False)
                else:
                    mini(c)
    ball(.207, color, z=level+2.73)


for x,y,k,c in [(-3.8,1.08,.72,cream), (-.35,3.87,.66,coral),
                (3.45,3.45,1,cream), (-3.42,-3.42,1,coral)]:
    with at(x,y,turn=-39,size=k):
        stand(1.05 if y>3 and k==1 else .84,c)

with at(3.31,-3.31,turn=34,size=.61):
    for i in range(2):
        d = 2.42-.94*i
        box(3.05, d-.09, .48, coral, .15, z=i*.56, seg=2)
        box(3.16, d, .105, cream, .16, z=i*.56+.455, seg=2)
        for s in (-1,1):
            for k in range(3):
                with at((k-1)*.98, s*(d/2-.235), (i+1)*.56, turn=180 if s>0 else 0):
                    mini((blush,cream,coral)[(k+i)%3])

sign(rr(2.02,1.3,.37,5), coral, cream, stick, cream)
finish('kkochi')
