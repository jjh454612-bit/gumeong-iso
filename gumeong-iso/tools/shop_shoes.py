"""공용 운동화. +x가 앞코, 원점은 밑창 중심."""
from shop_kit import *


def colors(*codes):
    return tuple(mat(c, MATTE) for c in codes)


milk, lining = colors('FFF4DE', '453836')


def _shoe(size, body, toe, lace, ankle, sole):
    with at(size=size):
        loft([(0,.94,.4,.17),(.035,1,.46,.2),(sole-.025,1,.46,.2),
              (sole,.97,.44,.2)], toe, 2)
        with at(z=sole):
            # 발등에서 발목으로 좁아지는 갑피와 푹 파인 입구
            def ring(w,d,x,z,slope=0):
                return [(u,v,z-slope*(u-x)) for u,v in rr(w,d,d/2,2,x)]
            skin([ring(.94,.416,0,0),ring(.93,.42,0,.09,.05),
                  ring(.78,.41,-.072,.184,.13),ring(.51,.4,-.20,ankle-.055),
                  ring(.46,.38,-.22,ankle),ring(.31,.25,-.23,ankle+.002),
                  ring(.28,.23,-.23,ankle-.09)],body)
            lathe([(.107,ankle-.09),(.126,ankle-.016)],lining,12,-.23)
            loft([(0,.3,.426,.14,.337,0),(.083,.29,.42,.14,.337,0),
                  (.136,.23,.35,.11,.32,0),(.158,.14,.24,.069,.29,0)],toe,2)
            # 발목 둘레의 둥근 파이핑
            tube([(u,v,ankle-.006) for u,v in rr(.384,.306,.146,2,-.223)],.022,body,4,True)
            for f in (.28,.68):
                x=.205-.165*f
                z=.148+(ankle-.207)*f
                tube([(x,-.163,z-.045),(x,-.106,z+.012),
                      (x,.106,z+.012),(x,.163,z-.045)],.024,lace,8)


def low(size, body, toe=milk, lace=milk):
    _shoe(size,body,toe,lace,.31,.125)


def high(size, body, toe=milk, lace=milk):
    _shoe(size,body,toe,lace,.51,.13)


def chunky(size, body, toe=milk, lace=milk):
    _shoe(size,body,toe,lace,.37,.19)


def till(length, body, top, trim, case):
    box(1.31,length,.19,trim,.24)
    box(1.26,length-.06,1.39,body,.23,.06,z=.16)
    box(1.32,length,.075,trim,.25,.03,z=1.475)
    counter_top(top,r=.32,ret=False,length=length)
    with at(-.1,-.66,COUNTER_H): register(case)
    with at(.29,.71,COUNTER_H): reader(case)


def bounded(build):
    # 공용 바닥 외곽과 벽 끝 장식만 필지 경계에 맞춘다.
    start = len(bm.verts)
    build()
    bm.verts.ensure_lookup_table()
    for v in bm.verts[start:]:
        for i in (0,1):
            v.co[i] = max(-4.5,min(4.5+(WIDE if i == 0 else 0),v.co[i]))
