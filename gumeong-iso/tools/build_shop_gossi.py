import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *

green, dark = mat('295741'), mat('193A30')
gold, sand = mat('D6AE65', METAL), mat('F4D493')
cat = smooth([(-.91,.04),(-.84,.72),(-.39,.55),(0,.59),(.39,.55),
              (.84,.72),(.91,.04),(.94,-.39),(.55,-.64),(0,-.71),
              (-.55,-.64),(-.94,-.39)], 3)
sign(cat, green, mat('F6EAD0'), gold, plate_inset=.085)

with at(*COUNTER):
    box(1.35, 4.89, .19, gold, .29)
    box(1.31, 4.84, 1.41, green, .28, z=.16)
    box(1.4, .96, 1.56, green, .2, x=-1.27, y=1.94)
    counter_top(gold, r=.32)
    face = smooth([(x*.64, z+(.2 if z > .7 else 0)) for x, z in cat[::3]], 3)   # 계산대를 낮출 때 눌리는 만큼 미리 갸름하게
    with at(.655, 0, .84, turn=90):
        frame(3.98, 1.07, .035, gold)
        with at(y=-.033, z=-.09, size=.76):
            slab(face, .08, green)
            tube([(x,-.04,z) for x,z in face], .044, gold, 6, True)
    with at(-.12,-1.4,COUNTER_H): register('295741')
    with at(.32,1.4,COUNTER_H): reader('295741')


def bag(light, w=.85):
    flap(w,.43,.56,sand if light else green,gold,strap='loop')


def paw():
    outline = smooth([(-.32,0),(-.45,.33),(-.38,.61),(-.22,.56),
                      (-.12,.8),(0,.83),(.12,.8),(.22,.56),(.38,.61),
                      (.45,.33),(.32,0),(0,0)], 3)
    slab([(x,max(0,z)) for x,z in outline], .38, green)
    for x,z,r in ((0,.235,.173),(-.26,.43,.088),(0,.59,.1),(.26,.43,.088)):
        ball(r,gold,x,-.186,z,8)


def shelves(w):
    box(w,1.18,.4,green,.09)
    for z in (.49,1.47,2.45):
        box(w,1.21,.12,gold,.085,.034,z=z-.12,seg=2)


with at(*BACK_A):
    shelves(2.53)
    arch = arc(2.65,1.19,21,z=2.71)
    slab([(-1.325,.04),*[(x,z) for x,y,z in arch],(1.325,.04)],.14,dark,y=.58)
    path = [(-1.325,0,.07),*arch,(1.325,0,.07)]
    skin([[(x+u*cos(a),v,z-u*sin(a)) for u,v in rr(.16,1.29,.055,2)]
          for (x,y,z),a in zip(path,[0]+[pi*i/20 for i in range(21)]+[pi])],green)
    tube([(x,-.645,z) for x,y,z in path],.045,gold,6)
    for s in (-1,1):
        ear = smooth([(s*x,z) for x,z in ((.45,3.72),(1.03,4.1),(1.14,3.26),(.96,3.38))],4)
        slab(ear,.85,green)
        slab([(s*.94,3.94),(s*.65,3.74),(s*1.02,3.46)],.05,gold,.018,-.427)
        for i in range(3):
            with at(.555*s,-.09,.49+i*.98): bag(s>0,.9)

with at(*BACK_B):
    shelves(2.56)
    wave = smooth([(-1.29,.22),(-1.29,2.9),(-1.19,3.48),(-.7,3.4),
                   (-.35,3.76),(0,3.84),(.35,3.76),(.7,3.4),(1.19,3.48),
                   (1.29,2.9),(1.29,.22),(1.15,.12),(-1.15,.12)],3)
    wave = [(x*.91,max(.09,z)) for x,z in wave]
    slab(wave,.16,green,y=.55)
    tube([(x,.47,z) for x,z in wave],.054,gold,6,True)
    for i in range(2):
        for k in range(3):
            with at(.848*(k-1),-.1,.49+i*.98):
                if i and not k: paw()
                else: bag((k+i)%2==0,.77)
    with at(-.57,-.1,2.45): tote(.96,.52,.7,green,sand,gold)
    with at(.57,-.1,2.45): paw()

with at(*ISLAND, turn=90):
    for i,d in enumerate((1.85,.68)):
        box(2.76,d-.1,.72,green,.09,z=.81*i)
        box(2.84,d,.12,gold,.1,z=.81*i+.69)
        for s in ([0] if i else [-1,1]):
            for k in (-1,1):
                with at(k*.64,s*.62,(i+1)*.81,turn=180 if s>0 or i and k>0 else 0):
                    bag(k==1 if i else k<0,.98)

with at(*SPIN,turn=45):
    disc(.62,.15,gold)
    disc(.075,2.34,green,seg=12)
    for i,r in enumerate((1,.92,.55)):
        z = .53+i*.93
        disc(r,.14,gold,z=z-.14)
        for s in ([-1,1] if i<2 else [0]):
            with at(s*.49,0,z,turn=s*9): tote(.77,.41,.54,green,gold,gold)
finish('gossi', floor=lambda: floor(green, [mat('F6EAD0'), mat('3F7A5C')], 6))
