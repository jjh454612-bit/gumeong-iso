"""주방, 욕실, 생활 소품."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from home_kit import *


def panel(w, d, h, color, x=0, y=0, z=0, r=.06):
    e = min(.03, h*.35, r*.6)
    loft([(z+t, w-2*k, d-2*k, r-k, x, y)
          for t, k in [(0,e), (e,0), (h-e,0), (h,e)]], color, 1)


def foliage(size=1):
    with at(size=size):
        lathe([(.26,0), (.34,.04), (.44,.68), (.42,.74), (.35,.74), (.34,.65)], POT, 16)
        disc(.36,.05,SOIL,z=.63,seg=12)
        for i in range(8):
            with at(turn=i*90 if i<4 else i*137):
                reach, top = (.64,1.96) if i<5 else (.36,2.8-i%3*.16)
                tube([(0,0,.62),(reach*.38,0,top-.47)],.035,LEAF_D,6)
                # 잎맥을 따라 휘는 넓은 잎
                skin([[(x+u*b,v*a,z-u*b*.5) for u,v in [(1,0),(0,1),(-1,0),(0,-1)]]
                      for x,z,a,b in [(reach*.25,top-.65,.04,.025),
                                      (reach*.52,top-.28,.225,.094),
                                      (reach*.82,top-.08,.18,.08),
                                      (reach,top,.018,.012)]], LEAF if i%2 else LEAF_D)


def faucet(color=STEEL):
    tube([(0,0,0),(0,0,.44),(0,-.08,.54),(0,-.32,.54),(0,-.38,.48),(0,-.38,.4)],.058,color)
    disc(.11,.09,color,seg=10)


def counter_height():
    # 소품 포함 높이를 맞추면서 세 조리대의 상판 높이를 통일한다.
    for v in K.bm.verts:
        v.co.z *= .82


def cabinet(w):
    panel(w-.33,1.24,.22,WOOD_D,y=.05)
    panel(w-.16,1.39,1.45,STONE,y=.06,z=.19)
    panel(w,1.6,.18,MARBLE,z=1.62,r=.1)


@item(limit=2500)
def kitchen():
    cabinet(6)
    with at(-1.77):
        doors(2.23,.23,1.35,-.65,CREAM,pull=STEEL)
        loft([(1.79,1.85,1.1,.17),(1.86,1.85,1.1,.17),(1.86,1.6,.89,.15),
              (1.811,1.51,.8,.13)], STEEL,2)
        panel(1.5,.79,.025,mat('88959D'),z=1.8,r=.12)
        disc(.1,.018,BLACK,z=1.82,seg=8)
        with at(y=.64,z=1.79,size=.84):
            faucet()
    drawers(1.38,.21,1.4,-.65,CREAM,pull=STEEL,x=.08)
    with at(1.86):
        panel(2.04,.12,1.37,STEEL,y=-.65,z=.22)
        panel(1.76,.07,.84,BLACK,y=-.73,z=.34)
        panel(1.5,.1,.095,STEEL,y=-.75,z=1.1,r=.045)
        for x in [-.67,-.32,.32,.67]:
            tube([(x,-.72,1.39),(x,-.8,1.39)],.085,BLACK)
        panel(1.88,1.33,.055,BLACK,z=1.79)
        for x,y,r in [(-.43,0,.43),(.43,.31,.265),(.43,-.3,.28)]:
            tube([(x+r*cos(t*pi/8),y+r*sin(t*pi/8),1.85) for t in range(16)],.022,STEEL,4,True)
    counter_height()


@item(limit=2500)
def kitchen_side():
    cabinet(3)
    doors(2.8,.22,1.38,-.65,CREAM,pull=STEEL)
    with at(-.91,.13,1.8):
        foliage(.174)
    with at(.72,0,1.8,size=.57):
        lathe([(.33,0),(.42,.09),(.36,.47),(.25,.63),(.24,.68)],STEEL,16)
        disc(.25,.06,BLACK,z=.66,seg=12)
        ball(.075,WOOD,z=.77,seg=8)
        tube([(-.27,0,.15),(-.51,0,.32),(-.62,0,.54)],[.15,.11,.085],STEEL)
        tube([(.25,0,.55),(.54,0,.55),(.59,0,.28),(.32,0,.16)],.06,BLACK)
    counter_height()


@item(limit=2500)
def kitchen_upper():
    panel(3.8,.75,1.59,STONE,-1.1,.075,3.11)
    with at(-1.1):
        doors(3.79,3.1,1.6,-.335,CREAM,4,STEEL)
    panel(1,.53,1.2,STEEL,1.89,.185,3.5)
    loft([(3.115,2.2,.9,.07,1.9,0),(3.26,2.2,.9,.07,1.9,0),
          (3.61,1.04,.55,.07,1.9,.175)],STEEL)
    panel(1.77,.55,.032,BLACK,1.9,0,3.1)


@item(limit=2500)
def island():
    panel(3.93,1.44,.2,WOOD_D)
    box(4.14,1.68,1.48,CREAM,z=.15)
    doors(4,.22,1.31,-.84,WOOD_L,4)
    box(4.4,1.9,.21,MARBLE,.16,.05,z=1.59)
    with at(-1.1,0,1.8,size=.94):
        lathe([(.27,0),(.43,.06),(.56,.31),(.5,.31),(.39,.13)],WOOD,16)
        for i,c in enumerate([BUTTER,mat('DD6544'),SAGE,mat('FAAC47')]):
            ball(.21,c,.245*cos(i*pi/2),.245*sin(i*pi/2),.31,10)
    counter_height()


@item(limit=2500)
def stool():
    legs(.98,.98, .91,WOOD,.065,.14)
    tube([(x,y,.55) for x,y in rr(.7,.7,.08,2)],.049,GOLD,closed=True)
    disc(.48,.13,WOOD,z=.84)
    disc(.5,.2,LINEN,z=.94,e=.09)
    box(.74,.16,.5,WOOD,.08,.06,y=.42,z=1)


def refrigerator(w,h,metal):
    finish = STEEL if metal else CREAM
    panel(w-.28,1.36,.19,BLACK,y=.08)
    box(w,1.45,h-.14,finish,.19,.13,y=.125,z=.14)
    panel(w-.19,.12,h-.37,BLACK,y=-.59,z=.25)
    for sign in (-1,1):
        if metal:
            box(1.27,.2,h-.15,finish,.095,.073,x=sign*.66,y=-.71,z=.15)
            x,z,length = sign*.18,1.35,1.4
        else:
            box(w,.21,2.09 if sign<0 else 1.31,finish,.104,.09,
                y=-.705,z=.15 if sign<0 else 2.29)
            x,z,length = -.68,2.35 if sign>0 else 1.58,.58
        tube([(x,-.76,z),(x,-.862,z+.08),(x,-.862,z+length-.08),(x,-.76,z+length)],
             .053,BLACK if metal else STEEL)
    if metal:
        panel(.66,.09,.84,BLACK,-.78,-.81,1.78)
        panel(.51,.1,.09,SKY,-.78,-.83,2.4,r=.04)


@item(limit=2500)
def fridge():
    with at(y=.032):
        refrigerator(1.9,3.6,False)


@item(limit=2500)
def fridge_steel():
    with at(y=.032):
        refrigerator(2.6,4,True)


@item(limit=2500)
def toilet():
    loft([(0,.76,1.26,.34,0,.16),(.14,.78,1.29,.36,0,.16),
          (.44,.62,1.12,.29,0,.22),(.78,1.18,1.74,.57),
          (.92,1.18,1.74,.57)],MARBLE,5)
    box(1.2,1.34,.155,WHITE,.59,.07,y=-.23,z=.92,seg=5)
    box(1.14,.47,1.11,MARBLE,.14,.06,y=.665,z=.73)
    box(1.2,.5,.12,WHITE,.15,.04,y=.65,z=1.82)
    disc(.107,.025,STEEL,y=.65,z=1.94,seg=12)


def bowl(w,d,h,r,color=MARBLE,free=False):
    # 외벽, 테두리, 안쪽 벽을 한 번에 잇는다.
    k = .64 if free else .91
    loft([(0,w*k,d*k,r*k),(.12*h,w*k+.09,d*k+.07,r*k),
          (.89*h,w,d,r),(.98*h,w,d,r),(h,w-.07,d-.07,r-.035),
          (h,w-.27,d-.27,r-.13),(.96*h,w-.34,d-.34,r-.16),
          (.33*h,w*k-.24,d*k-.24,r*k-.12)],color,6)


@item(limit=2500)
def basin():
    panel(1.57,.94,.17,WOOD_D)
    box(1.76,1,1.2,WOOD_L,y=.06,z=.15)
    doors(1.72,.21,1.08,-.46,CREAM)
    box(1.9,1.2,.13,MARBLE,z=1.34)
    with at(0,-.14,1.46):
        bowl(1.6,.88,.32,.35)
        disc(.085,.03,STEEL,z=.1,seg=10)
    with at(0,.45,1.47,size=1.25):
        faucet()
    box(1.67,.12,1.78,WOOD,.06,.035,y=.54,z=2.22)
    box(1.52,.06,1.63,MIRROR,.05,.02,y=.465,z=2.295)


@item(limit=2500)
def bath():
    bowl(4,1.9,1.3,.23)
    disc(.11,.025,STEEL,x=-1.29,z=.425,seg=12)


@item(limit=2500)
def bath_free():
    with at(y=-.07):
        bowl(4.2,1.86,1.4,.92,free=True)
        disc(.1,.025,GOLD,z=.46,seg=12)
    disc(.13,.12,GOLD,x=-.87,y=.86,seg=12)
    tube([(-.87,.86,.08),(-.87,.86,1.28),(-.87,.73,1.39),(-.87,.24,1.39),(-.87,.24,1.25)],.073,GOLD)


@item(limit=2500)
def shower():
    box(2,2,.13,MARBLE,.13)
    disc(.13,.023,STEEL,z=.12,seg=12)
    for x,y in [(-.95,-.95),(-.95,.95),(.95,.95)]:
        disc(.05,3.66,STEEL,x,y,.12,seg=8)
    for z in [.16,3.75]:
        tube([(-.95,-.96,z),(-.95,.95,z),(.96,.95,z)],.05,STEEL)
    tube([(0,.82,1.42),(0,.82,3.44),(0,.68,3.59),(0,.06,3.59),(0,.06,3.45)],.061,STEEL)
    disc(.35,.12,STEEL,y=.06,z=3.36)
    disc(.3,.035,BLACK,y=.06,z=3.34,seg=16)
    tube([(-.32,.81,1.48),(.32,.81,1.48)],.105,STEEL)


@item(limit=2500)
def plant_big():
    foliage()


@item(limit=2500)
def plant_small():
    with at(size=.5):
        lathe([(.5,0),(.68,.09),(.76,1.04),(.66,1.04),(.66,.96)],POT,16)
        disc(.67,.06,SOIL,z=.92,seg=12)
        for i in range(7):
            with at(turn=i*137, y=0):
                tube([(0,0,.95),(.43,0,1.73),(.71,0,2.15),(.86,0,2.24)],
                     [.06,.23,.155,.03],LEAF if i%2 else LEAF_D)
        tube([(0,0,1),(0,0,2.26),(0,0,2.8)],[.07,.25,.03],LEAF)


@item(limit=2500)
def plant_tree():
    lathe([(.38,0),(.47,.06),(.59,.85),(.54,.91),(.47,.91),(.46,.8)],POT,18)
    disc(.49,.06,SOIL,z=.78,seg=12)
    disc(.115,1.22,WOOD_D,z=.8,seg=10)
    ball(.8,LEAF,z=2.2,seg=16)
    ball(.44,LEAF_D,-.33,.2,1.94)
    ball(.46,LEAF,.32,-.34,2.39)


@item(limit=2500)
def drying():
    for x in [-1.21,1.21]:
        for s in [-1,1]:
            tube([(x+s*.03,s*.6,.035),(x+s*.03,-s*.57,1.64)],.055,STEEL)
        tube([(x,-.6,1.64),(x,.6,1.64)],.06,STEEL)
    for y in [-.49,0,.49]:
        tube([(-1.24,y,1.62),(1.24,y,1.62)],.05,STEEL)
    for x,y,c,w,h in [(-.53,-.49,SKY,1,1.07),(.54,-.49,LINEN,.89,.83),
                      (0,.49,PINK_L,1.71,1.14)]:
        box(w,.17,h,c,.08,.068,x,y,1.7-h)
        panel(w-.065,.19,.084,WHITE,x,y,1.84-h)


@item(limit=2500)
def rug_round():
    lathe([(2.97,0),(3,.014),(2.98,.028)],WOOD_L,48)
    for r,z,c in [(2.87,.032,LINEN),(2.66,.036,WOOD_L),(2.58,.04,CREAM)]:
        lathe([(r,z-.01),(r,z)],c,48)


@item(limit=2500)
def rug_rect():
    for i,(k,c) in enumerate([(0,WOOD_L),(.17,LINEN),(.45,WOOD),(.54,CREAM)]):
        panel(7-k,5-k,.02-i*.001,c,z=i*.006,r=.16)
    for i in range(-4,5):
        for s in [-1,1]:
            with at(i*.67,s*1.88,.032,45):
                panel(.34,.34,.008,WOOD_L,r=.04)
    for w,z,c in [(3,.037,WOOD_L),(2.58,.04,LINEN)]:
        outline = [(w/2,0),(0,w*.34),(-w/2,0),(0,-w*.34)]
        skin([[(x,y,t) for x,y in outline] for t in (.031,z)],c)


run()
