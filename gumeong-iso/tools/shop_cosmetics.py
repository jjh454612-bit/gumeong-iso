"""화장품 매장의 공용 상품. 바닥 중앙이 원점이고 정면은 -y."""
from shop_kit import *


def lipstick(case, rim, tint):
    disc(.25, .58, case, e=.055, seg=18)
    disc(.255, .09, rim, z=.48, seg=18)
    disc(.195, .27, rim, z=.57, seg=18)
    skin([[(r*cos(a), r*sin(a), z-k*r*cos(a)) for a in (pi*i/10 for i in range(20))]
          for r,z,k in ((.157,.84,0),(.157,1.22,.65),(.14,1.27,.65),(.1,1.29,.65))], tint)


def cream(body, cap, rim):
    lathe([(.32,0),(.41,.05),(.45,.16),(.45,.34),(.41,.41)],body,16)
    disc(.42,.08,rim,z=.41,seg=16)
    lathe([(.43,.49),(.44,.56),(.4,.66),(.3,.69)],cap,16)


def perfume(body, rim, cap):
    loft([(0,.69,.49,.19),(.06,.87,.61,.23),(.25,1,.68,.28),
          (.57,.98,.66,.26),(.74,.78,.54,.21),(.81,.33,.32,.14)],body,5)
    disc(.19,.15,rim,z=.81,seg=16)
    ball(.224,cap,z=1.12,seg=16,flat=.95)
    with at(0,-.33,.4,tilt=90):
        disc(.186,.04,rim,e=.016,seg=18)
        disc(.14,.018,cap,z=.04,seg=18)


def squeeze(body, cap, band):
    disc(.216,.23,cap,seg=14)
    loft([(.23,.41,.41,.2),(.34,.48,.4,.18),(.99,.65,.09,.04)],body)
    box(.66,.1,.084,body,.04,.02,z=.99)
    loft([(.4,.504,.39,.17),(.54,.54,.325,.145)],band)


def brushes(cup, rim, hair):
    lathe([(.23,0),(.27,.06),(.29,.53)],cup,14)
    disc(.305,.07,rim,z=.53,seg=14)
    for i in (-1,0,1):
        with at(.14*i,0,.56,lean=14*i):
            h=.5 if i==0 else .31
            disc(.047,h,rim,seg=8)
            ball(.129,hair,z=h+.14,seg=10,flat=1.5)


def compact(case, rim, powder):
    disc(.39,.17,case,seg=16)
    disc(.37,.05,rim,z=.17,seg=16)
    disc(.316,.04,powder,z=.22,seg=16)
    with at(0,.31,.16,tilt=72):
        disc(.386,.088,case,y=.35,seg=16)
        disc(.31,.02,mat('DCEBF3',GLOSS),y=.35,z=.088,seg=16)


def mirror(rim, foot):
    disc(.36,.1,foot,seg=18)
    disc(.066,.52,rim,seg=10)
    with at(0,0,1,tilt=80):
        disc(.675,.14,rim,z=-.07,e=.06,seg=32)
        disc(.577,.035,mat('BDDCE6',GLOSS),z=.07,seg=32)
        for x in (-.28,-.13):
            tube([(x-.11,0,.105),(x+.14,.32,.105)],.023,mat('F8FFFF'),6)


def desk(length, body, edge, top, pos):
    staff(-1.29,0)
    box(1.35,length,1.55,body,.49,.08,seg=5)
    for z in (.07,1.43):
        box(1.38,length+.04,.12,edge,.5,z=z,seg=5)
    counter_top(top,r=.56,length=length,ret=False)
    with at(-.1,-.69,COUNTER_H): register(pos)
    with at(.14,.77,COUNTER_H,size=.7,turn=90): mirror(edge,body)


def vanity(body, top, edge, tint):
    box(2.68,1.13,.94,body,.55,.09,seg=6)
    box(2.73,1.18,.11,edge,.58,z=.1,seg=6)
    box(2.84,1.26,.17,top,.6,.06,z=.94,seg=6)
    with at(0,.21,1.11): mirror(edge,body)
    with at(-.94,0,1.11,size=.82): brushes(body,edge,mat('684336'))
    with at(.91,.06,1.11,size=.83): lipstick(body,edge,tint)
    with at(.36,-.31,1.11,size=.53): cream(top,tint,edge)


def bounded(build):
    # 공용 바닥과 벽의 돌출된 테만 매장 경계에 맞춘다.
    start = len(bm.verts)
    build()
    bm.verts.ensure_lookup_table()
    for v in bm.verts[start:]:
        for i in (0,1):
            v.co[i] = max(-4.5,min(4.5+(WIDE if i == 0 else 0),v.co[i]))


def tiles(*args):
    def build():
        start = len(bm.verts)
        floor(*args)
        bm.verts.ensure_lookup_table()
        for v in bm.verts[start:]:
            v.co.x *= 9/9.08
            v.co.y *= 9/9.08
    return build
