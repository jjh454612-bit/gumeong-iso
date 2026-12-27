"""거실, 식당, 취미, 테라스 가구."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from home_kit import *

EBONY = mat('252432', GLOSS)
CORAL = mat('EE7743')
FELT = mat('30865F', MATTE)


def pad(w,d,h,c,x=0,y=0,z=0,r=.16):
    box(w,d,h,c,r,min(.114,r*.74),x,y,z,2)


def pillow(x,y,z,angle,side,c):
    with at(x,y,z,angle,tilt=-16,lean=side*12):
        pad(.68,.33,.66,c,z=-.33)


def couch(w,n,blue=False):
    d = 2 if blue else 1.9
    body,seat = (NAVY,LINEN) if blue else (PINK,PINK_L)
    legs(w,d,.27,WOOD_D,.088,.21)
    pad(w,d,.42,body,z=.22)
    for s in (-1,1):
        pad(.38,d-.06,.75,body,s*(w/2-.204),0,.49)
    k = (w-.74)/n
    for i in range(n):
        x = (i-(n-1)/2)*k
        pad(k-.02,d-.43,.33,seat,x,-.208,.58)
        with at(x,d/2-.32,1.11,tilt=-7):
            pad(k-.01,.51,1.18,body,z=-.59,r=.21)
    if n>1:
        for s in (-1,1):
            pillow(s*(w/2-.86),.16,1.22,s*24,s,LINEN if not blue else BUTTER)


@item(limit=2500)
def sofa2():
    couch(4,2)


@item(limit=2500)
def armchair():
    couch(2,1)


@item(limit=2500)
def sofa_navy():
    couch(5.6,3,True)


@item(limit=2500)
def armchair_navy():
    couch(2.1,1,True)


@item(limit=7000)
def sofa_corner():
    with at(0,1.63):
        legs(7,1.94,.26,WOOD_D)
        pad(7,1.94,.41,PINK,z=.21)
        for i in range(4):
            x = (i-1.5)*1.53
            pad(1.51,1.49,.35,PINK_L,x,-.22,.58)
            pad(1.52,.5,1.16,PINK,x,.72,.54)
        pad(.42,1.91,.73,PINK,3.28,0,.5)
    with at(-2.53,-.97,turn=90):
        legs(3.26,1.94,.26,WOOD_D)
        pad(3.26,1.94,.4,PINK,z=.215)
        for i in range(2):
            pad(1.41,1.48,.35,PINK_L,-.49+i*1.43,-.22,.58)
        pad(.42,1.91,.73,PINK,-1.41,0,.5)
    for i in range(3):
        pad(.46,1.71,1.17,PINK,-3.26,-1.73+i*1.73,.54)
    pillow(2.57,1.84,1.25,26,1,LINEN)
    pillow(-2.51,1.65,1.23,-45,-1,LINEN)
    pillow(-2.78,-1.57,1.25,-70,-1,BUTTER)


def arc_pad(a,b,inner,outer,z,h,c,n):
    # 둥근 단면을 반원 경로에 따라 연결한다.
    profile = rr(outer-inner,h,min(.12,h*.38),1,(inner+outer)/2,z+h/2)
    skin([[(r*cos(t),r*sin(t)-2.1,v) for r,v in profile]
          for t in [a+(b-a)*i/n for i in range(n+1)]],c)


@item(limit=2500)
def sofa_curve():
    arc_pad(0,pi,2.58,4,0,.27,GOLD,16)
    arc_pad(0,pi,2.32,4.2,.21,.45,NAVY_D,20)
    arc_pad(0,pi,3.69,4.18,.55,1.17,NAVY,20)
    for i in range(5):
        arc_pad(i*pi/5+.004,(i+1)*pi/5-.004,2.34,3.72,.61,.33,LINEN,4)
    for s in [-1,1]:
        pillow(s*2.97,-.61,1.24,s*63,s,BUTTER)


@item(limit=2500)
def coffee_round():
    legs(1.45,1.45,.67,WOOD,.094,.17)
    disc(.86,.11,WOOD_D,z=.55)
    disc(1.1,.17,WOOD,z=.63,e=.074,seg=32)


@item(limit=2500)
def coffee_rect():
    legs(3,1.6,.66,WOOD,.095,.27)
    box(3,1.6,.19,WOOD,.36,.069,z=.61,seg=5)


@item(limit=2500)
def coffee_marble():
    legs(3,1.6,.47,GOLD,.087,.24)
    box(2.93,1.54,.09,GOLD,.23,z=.39)
    box(3,1.6,.13,MARBLE,.25,z=.46)
    with at(-.84,.11,.59):
        lathe([(.13,0),(.18,.14),(.16,.17),(.14,.15)],WOOD,12)
        for i in range(5):
            with at(turn=i*72):
                tube([(0,0,.13),(.115,0,.18),(.21,0,.23)],[.035,.066,.01],LEAF if i%2 else LEAF_D,6)


def dining(n,w,d):
    deluxe = n==8
    wood = WOOD_D if deluxe else WOOD
    tw = w-1.96 if n!=4 else w
    td = 2 if n==2 else d-1.96
    legs(tw,td,1.36,wood,.11,.22)
    box(tw,td,.17,WOOD_L if deluxe else WOOD,.18,.055,z=1.28)
    places = []
    if n!=4:
        for s in (-1,1):
            places.append((s*(w/2-.49),0,-s*90,s*(tw/2-.47),0))
    if n>2:
        count = 3 if deluxe else 2
        for i in range(count):
            x = (i-(count-1)/2)*(1.48 if deluxe else tw*.45)
            for s in [-1,1]:
                places.append((x,s*(d/2-.49),0 if s>0 else 180,x,s*(td/2-.48)))
    for x,y,turn,px,py in places:
        if n<6:
            chair(x,y,turn)
        else:
            with at(x,y,turn=turn):
                for a in [-.38,.38]:
                    for b in [-.38,.38]:
                        tube([(a,b,0),(a,b,1.65 if b>0 else .86)],.066,wood,8)
                pad(.98,.98,.18,LINEN,z=.74,r=.11)
                pad(.96,.2,.64,NAVY if deluxe else wood,y=.39,z=1.12,r=.09)
        if deluxe:
            lathe([(.23,1.45),(.36,1.5),(.34,1.53),(.23,1.48)],WHITE,12,px,py)
    if deluxe:
        lathe([(.17,1.45),(.23,1.72),(.11,1.91)],GOLD,12)
        for i,c in enumerate([PINK,LINEN,CORAL,PINK_L,BUTTER]):
            with at(turn=i*72):
                tube([(0,0,1.82),(.21,0,2.14)],.036,LEAF_D,6)
                ball(.162,c,.21,0,2.14+i%2*.09,8)


@item(limit=7000)
def dining2():
    dining(2,4.4,2)


@item(limit=7000)
def dining4():
    dining(4,4.4,4.6)


@item(limit=7000)
def dining6():
    dining(6,5.6,4.6)


@item(limit=7000)
def dining8():
    dining(8,7,4.8)



def flames():
    for i,x in enumerate([-.42,.42,0]):
        h = [.72,.85,1.08][i]
        for y,c,k in [(0,mat('FF742B',LIT),1),(-.14,GLOW,.59)]:
            skin([[(x+offset+r*cos(j*pi/5),y+r*.75*sin(j*pi/5),k*h*z)
                   for j in range(10)] for z,r,offset in
                  [(0,.15,0),(.29,.31*k,0),(.58,.19*k,.06),(1,.012,-.08)]],c)
    for s in [-1,1]:
        tube([(-.77,.23*s,.12),(.77,-.23*s,.14)],.13,WOOD_D)


@item(limit=2500)
def fireplace():
    pad(3.6,1.3,.3,STONE)
    pad(3.12,.32,2.75,BLACK,y=.47,z=.25)
    for s in [-1,1]:
        pad(.64,1,2.54,MARBLE,1.29*s,.09,.26)
        for z in [.29,2.33]:
            pad(.77,1.12,.33,CREAM,1.29*s,.06,z)
    pad(3.26,1.05,.69,MARBLE,y=.08,z=2.44)
    pad(3.6,1.26,.32,WHITE,z=3.08)
    box(1.93,.22,.12,GOLD,.05,y=-.41,z=2.32)
    with at(0,-.1,.3,size=1.23):
        flames()


@item(limit=2500)
def fireplace_round():
    lathe([(.93,0),(1.16,.11),(1.2,.28),(1.12,.45),(.89,.51)],BLACK,24)
    disc(.91,.08,GOLD,z=.46,seg=20)
    for x in [-.76,.76]:
        disc(.081,1.36,BLACK,x,.32,.51,seg=8)
    with at(z=.54):
        flames()
    lathe([(1.15,1.77),(1.2,1.85),(1.16,1.96),(.39,2.49),(.34,2.6),(.34,3.2)],BLACK,24)


@item(limit=7000)
def piano():
    outline = [(-2.2,-1.12),(-2.2,1.63),(-2.07,2.14),(-1.76,2.48),
               (-1.23,2.69),(-.58,2.7),(-.14,2.54),(.2,2.14),(.42,1.43),
               (.75,.99),(1.21,.74),(1.81,.57),(2.13,.29),(2.2,-.06),(2.2,-1.12)]
    outline = [(x,-y) for x,y in outline]
    for x,y in [(-1.85,-1),(1.85,-1),(-1,2.04)]:
        lathe([(.1,0),(.14,.16),(.21,1.26)],EBONY,10,x,y)
        disc(.15,.12,GOLD,x,y,.05,seg=10)
    with at(z=1.48,tilt=90):
        slab(outline,.62,EBONY,.07)
    with at(z=1.79,size=.93,tilt=90):
        slab(outline,.055,WOOD,.015)
    for i in range(6):
        x = -1.51+i*.5
        tube([(x,-.89,1.83),(x,2-i*.29,1.83)],.04,GOLD)
    with at(x=-2.16,z=1.81,lean=-15):
        with at(x=2.16,tilt=90):
            slab(outline,.13,EBONY,.045)
    tube([(1.63,-.64,1.8),(1.32,-.45,2.745)],.058,GOLD)
    pad(4.38,.68,.22,EBONY,y=-1.39,z=1.18,r=.09)
    for s in [-1,1]:
        pad(.24,.69,.42,EBONY,2.077*s,-1.39,1.2,.09)
    for i in range(28):
        x = (i-13.5)*.139
        box(.133,.57,.09,WHITE,.02,.012,x,-1.415,1.39,1)
        if i%7 in [0,1,3,4,5]:
            box(.078,.36,.096,BLACK,.02,.012,x+.0695,-1.32,1.474,1)
    with at(y=-2.32):
        legs(1.87,.76,.76,EBONY,.08,.13)
        pad(1.87,.76,.22,BLACK,z=.72,r=.104)


@item(limit=2500)
def billiard():
    for x in [-1.94,1.94]:
        for y in [-.97,.97]:
            lathe([(.19,0),(.26,.17),(.21,.39),(.3,.78)],WOOD_D,8,x,y)
    pad(5,2.9,.55,WOOD_D,z=.69)
    box(4.61,2.53,.11,FELT,.12,z=1.16,seg=2)
    for x in [-2.18,0,2.18]:
        for y in [-1.14,1.14]:
            lathe([(.143,1.26),(.143,1.29)],BLACK,10,x,y)
    for i,c in enumerate([WHITE,CORAL,BUTTER,WHITE,NAVY]):
        ball(.118,c,[-1.3,.65,.87,.91,.44][i],[.1,.33,.2,.47,-.41][i],1.386,8)
    tube([(-2.08,-.98,1.313),(1.93,-.62,1.313)],[.052,.032],WOOD_L)
    tube([(-2.11,-.983,1.314),(-.91,-.875,1.314)],[.061,.055],BLACK)


@item(limit=2500)
def aquarium():
    pad(5.6,1.3,.93,BLACK,r=.11)
    pad(5.6,1.3,.21,BLACK,z=2.99,r=.088)
    box(5.44,.18,2.17,mat('61ACBF'),.08,y=.55,z=.86,seg=2)
    for s in [-1,1]:
        box(.14,1.22,2.15,mat('65B6C4'),.061,x=s*2.69,z=.89,seg=1)
    pad(5.32,1.17,.2,WOOD_L,z=.91,r=.08)
    for i,x in enumerate([-2.21,-1.69,-.51,.98,2.16]):
        for s in [-1,1]:
            h = .68+((i+s)%3)*.27
            tube([(x,.16,1.04),(x+s*.18,.1,1+h*.56),(x+s*.29,.19,1+h)],
                 [.058,.148,.012],LEAF_D if s<0 else LEAF,6)
    for i,(x,z,c) in enumerate([(-1.88,2.17,CORAL),(-.88,1.77,BUTTER),(.12,2.09,WHITE),
                                (.94,1.67,CORAL),(1.86,2.14,BUTTER)]):
        with at(x,-.34,z,180 if i%2 else 0):
            tube([(-.31,0,0),(-.04,0,0),(.18,0,0),(.28,0,0)],[.045,.175,.14,.045],c,8)
            tube([(-.48,0,0),(-.24,0,0)],[.162,.035],c,6)
            for s in [-1,1]:
                tube([(.138,s*.115,.039),(.138,s*.16,.039)],.035,BLACK,6)


@item(limit=2500)
def sunbed():
    legs(1.7,4.2,.53,WOOD,.085,.23)
    pad(1.7,4.2,.27,WOOD,z=.41,r=.096)
    pad(1.63,2.67,.27,LINEN,y=-.72,z=.59)
    with at(0,.61,.72,tilt=32):
        pad(1.63,1.67,.28,LINEN,y=.84,z=-.14)
        pad(1.31,.49,.21,CREAM,y=1.36,z=.12,r=.17)
    for x in [-.61,.61]:
        tube([(x,1.68,.51),(x,1.68,1.27)],.072,WOOD)


@item(limit=2500)
def parasol():
    disc(.44,.19,STONE,seg=16)
    disc(.089,3.94,WOOD,z=.14,seg=12)
    start = len(K.bm.faces)
    skin([[(r*cos(i*pi/10),r*sin(i*pi/10),z+fall*(i%2)) for i in range(20)]
          for r,z,fall in [(.06,4.1,0),(1.68,3.67,.012),(2.2,3.42,.055),
                           (2.2,3.22,.086),(2.14,3.23,.086),(2.14,3.39,.05),
                           (1.65,3.6,.012),(.06,4.03,0)]],CREAM)
    for j,f in enumerate(list(K.bm.faces)[start:start+140]):
        if j%4 in (1,2):
            f.material_index = LINEN
    ball(.117,WOOD,z=4.083,seg=10)


run()
