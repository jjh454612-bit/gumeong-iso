import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *


def angles(n):
    return [2*pi*i/n for i in range(n)]


def ring(c):
    tube([(.26*cos(t), 0, .32+.26*sin(t)) for t in angles(20)], .06, gold, 8, True)
    disc(.145, .09, gold, z=.55, seg=12)
    ball(.16, c, z=.68, flat=.82)


def necklace(body, c):
    loft([(0,.64,.45,.19), (.09,.72,.48,.21), (.52,1,.59,.28),
          (.65,1.04,.6,.29), (.8,.72,.47,.22), (.97,.6,.42,.2),
          (1,.53,.36,.17)], body)
    path = flow([(-.3,.08,.93), (-.35,-.17,.78), (-.23,-.3,.54),
                 (0,-.33,.38), (.23,-.3,.54), (.35,-.17,.78), (.3,.08,.93)], 3)
    tube(path, .041, gold, 6)
    for x,y,z in path[1::2]:
        ball(.075, bead, x,y,z,8)
    tube(flow([(-.3,.08,.93), (0,.22,.84), (.3,.08,.93)]), .042, gold, 6)
    for x in (-.17,0,.17):
        ball(.078,bead,x,.22-abs(x)*.32,.84+abs(x)*.26,8)
    ball(.15, c, 0,-.35,.29, flat=1.14)


black = mat('22232A')
white = mat('FFFFFF')
green = mat('86AF48')
leaf = mat('5F8F38')
bead = mat('22916D', GLOSS)
gold = mat('E6B969', METAL)

# 간판은 길 쪽 (계산대가 뒤쪽 모서리를 쓴다)
POST = (3.7, 3.65, 0)
# 둥근 귀가 달린 흰 간판
half = [(0,-.68), (.72,-.58), (1,-.28), (.98,.23), (1.1,.49),
        (.99,.77), (.7,.84), (.48,.65), (0,.71)]
sign([(x*.93,z) for x,z in smooth(half+[(-x,z) for x,z in half[-2:0:-1]], 3)], green, white, green, black, thick=.1, plate_inset=.09, spot=POST)
with piece(2), at(*POST, turn=45):
    for s in (-1,1):
        with at(.734*s,-.059,2.965,tilt=90):
            disc(.286,.054,black,e=.038,seg=16)

# 부채꼴형: 뒤쪽 모서리의 비스듬한 계산대를 향해 진열대가 두 줄 부채꼴로 펼쳐진다
L = 3.7
with counter(-1.75, 1.75, -45, L):
    staff(-1.4, 0)
    box(COUNTER_D, L, 1.56, black, .3, seg=6)
    for z in (0, 1.44): box(COUNTER_D+.05, L+.05, .12, green, .32, z=z, seg=6)
    counter_top(white, r=.36, ret=False, length=L)
    with at(COUNTER_D/2, 0, .82, turn=90):      # 앞면의 판다 발바닥
        with at(0, 0, 0, tilt=90):
            disc(.3, .06, white, 0, -.1, -.0, .02, 20)
            for x, y in ((-.36, .22), (-.13, .38), (.13, .38), (.36, .22)): disc(.12, .06, white, x, y, 0, .02, 14)
    with at(-.1, -.95, COUNTER_H): register('22232A')
    with at(.25, .95, COUNTER_H): reader('86AF48')


def bamboo(x, y, h, lean=0, r=.13):
    """마디가 있는 대나무 한 줄기와 잎"""
    with at(x, y, 0, lean=lean):
        n = round(h/.75)
        for i in range(n):
            disc(r, h/n-.02, green, z=i*h/n, e=.03, seg=12)
            disc(r+.025, .05, leaf, z=(i+1)*h/n-.05, e=.02, seg=12)
        for i, (z, a) in enumerate(((h*.62, 20), (h*.8, 200), (h*.97, 110), (h*.97, 290))):
            with at(0, 0, z, turn=a):
                for d in (-28, 24):
                    with at(0, 0, 0, turn=d):
                        tube([(.08, 0, 0), (.3, 0, .13), (.55, 0, .1), (.8, 0, -.08)], [.03, .1, .085, .012], leaf, 6)


def planter(x, y, turn, stalks):
    with at(x, y, 0, turn=turn):
        box(1.9, .72, .5, black, .2, .05, seg=4)
        box(1.96, .78, .1, green, .22, .03, z=.42, seg=4)
        for sx, h, l in stalks: bamboo(sx, 0, h, l)


def tray(r,z):
    disc(r,.13,black,z=z-.17)
    disc(r-.1,.065,white,z=z-.065)


def bracelet():
    for i,t in enumerate(angles(12)):
        ball(.107,(bead,white,black)[i%3],.36*cos(t),.36*sin(t),.107,8)


def tower(levels):
    disc(.48,.14,black)
    disc(.14,levels[0],green,seg=12)
    for z in levels:
        tray(.76,z)
    if len(levels) == 1: return
    for x in (-.66,.66):
        disc(.075,levels[-1]-levels[0],green,x,0,levels[0],seg=10)


def fan(r, angle):
    """계산대 뒤 모서리에서 부채꼴로 잰 자리. 앞면은 바깥쪽을 본다"""
    a = radians(angle)
    return dict(x=-3.0+r*cos(a), y=3.0+r*sin(a), turn=angle+90)


planter(.75, 3.68, 0, ((-.6, 3.5, -3), (0, 4.2, 2), (.6, 3.1, 5)))
planter(-3.68, -1.0, 90, ((-.6, 3.0, -4), (0, 3.8, 0), (.6, 3.3, 4)))

# 안쪽 줄: 목걸이 셋
for angle, body, c in ((-14, black, bead), (-45, white, black), (-76, black, bead)):
    with at(**fan(4.75, angle)):
        disc(.6, .95, black if body == white else white)
        disc(.64, .11, green)
        tray(.74, 1.1)
        with at(z=1.1, size=.92): necklace(body, c)

# 바깥 줄: 반지, 귀걸이, 팔찌
with at(**fan(7.15, -25)):
    tower([.74])
    with at(z=.74):
        tube([(-.38,0,.85),(.38,0,.85)],.04,gold)
        disc(.042,.85,gold,seg=8)
        for x in (-.26,.26):
            disc(.029,.24,gold,x,0,.61,seg=8)
            ball(.16,bead,x,0,.45,flat=1.45)
with at(**fan(8.0, -45)):
    disc(.86,.7,white)
    disc(.95,.14,black)
    tray(1.11,.88)
    for x, c in ((-.5, bead), (.5, black)):
        with at(x,0,.88,size=1.1): ring(c)
with at(**fan(7.15, -65)):
    tower([.74])
    with at(z=.74,size=1.2): bracelet()

finish('pandada')
