"""영화관 로비 (13×18칸 한 층에서 상영관 자리 x -20~-1.6, y 0~27.6 만 뺀 전부). 좌표 원점은 층 한가운데.
엘리베이터(왼쪽 벽 y -4.6)에서 빨간 길이 상영관 복도까지 이어진다. 오른쪽 안쪽이 팝콘 매점."""
import sys, random
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *
import shop_kit
import shop_cafe as cafe

W, D = 39.4, 55.2
big(W, D, 0, -1)
HX = 3.05                                   # 복도 가운데
shop_kit._gate = Matrix.Translation((-14.5, -4.6, 0)) @ Matrix.Translation((-GATE_X, 0, 0))      # 엘리베이터에서 내리면 바로 지나는 곳
random.seed(3)
RED, RED2, CREAM, NAVY = mat('A83A44'), mat('C9505A'), mat('F7EBD3'), mat('33527E')
GOLD, DARK, GREY, YEL = mat('DCAE52', METAL), mat('3B3A42'), mat('B4B8BE', METAL), mat('E9B44C')
CORN, CORN2, LITC, SCR, WHITE = mat('FFF1C4'), mat('FFDF8E'), mat('FFE7AE', LIT), mat('A9E0EE', LIT), mat('FFFFFF')


def corn(r, h, n, x=0, y=0, z=0, s=.13):
    """수북한 팝콘"""
    lathe([(r, z), (r*.85, z+h*.5), (r*.45, z+h*.9), (.01, z+h)], CORN2, 12, x, y)
    for i in range(n):
        a, q = i*2.4, sqrt((i+.5)/n)
        ball(s, (CORN, CORN, CORN2)[i % 3], x+r*.88*q*cos(a), y+r*.88*q*sin(a), z+h*(1-q**2)*.95+.02, 6)


def bucket(s=1):
    """줄무늬 팝콘 통"""
    with at(size=s):
        n = 16
        for i in range(n):
            a, b = 2*pi*i/n, 2*pi*(i+1)/n
            m = shop_kit._stack[-1]
            f = bm.faces.new([bm.verts.new(m @ Vector((r*cos(t), r*sin(t), z))) for r, z, t in ((.24, 0, a), (.24, 0, b), (.34, .62, b), (.34, .62, a))])
            f.material_index = RED2 if i % 2 else WHITE
        tube([(.34*cos(2*pi*i/16), .34*sin(2*pi*i/16), .62) for i in range(16)], .025, WHITE, 5, True)
        corn(.31, .24, 11, z=.58, s=.1)


def cup(c):
    lathe([(.13, 0), (.19, .5), (.17, .5), (.01, .5)], c, 12); lathe([(.2, .48), (.2, .55), (.01, .58)], WHITE, 12)
    tube([(.03, 0, .55), (.05, 0, .82)], .025, RED2, 5)


def popper(w=2.3):
    """불 켜진 팝콘 기계. 앞면 -y"""
    d = 1.5
    box(w, d, .34, RED, .1, .05); box(w+.04, d+.04, .08, GOLD, .1, .03, z=.3)
    box(w-.2, d-.24, .05, LITC, .05, .02, z=.38)
    box(w-.16, .08, 1.7, LITC, .04, .02, y=d/2-.1, z=.36)
    for sx in (-1, 1):
        for sy in (-1, 1): box(.12, .12, 1.7, GOLD, .04, .03, x=sx*(w/2-.08), y=sy*(d/2-.08), z=.36)
    corn(w*.42, .72, 34, z=.4, y=.02, s=.15)
    lathe([(.05, 2.05), (.05, 1.72), (.3, 1.7), (.34, 1.4), (.2, 1.3), (.01, 1.3)], GREY, 14)
    box(w+.12, d+.12, .34, RED, .14, .07, z=2.02); box(w-.3, d-.2, .3, RED2, .3, .1, z=2.32, seg=4)
    box(w*.5, .06, .2, LITC, .08, .02, y=-d/2-.07, z=2.09)


def soda(c):
    box(1.15, 1.2, .24, DARK, .1, .05); box(1.05, .6, 1.75, c, .12, .06, y=.26, z=.1)
    box(1.12, 1.15, .62, c, .14, .07, z=1.4); box(.8, .05, .34, LITC, .1, .02, y=-.59, z=1.54)
    for i in range(3):
        box(.16, .2, .26, DARK, .05, .03, x=-.32+.32*i, y=-.34, z=1.18)
        disc(.08, .05, (RED2, YEL, NAVY)[i], -.32+.32*i, -.34, 1.13, e=.02, seg=8)
    box(.9, .7, .05, GREY, .05, .02, y=-.2, z=.24)


# ---- 팝콘 매점 (오른쪽 안쪽) ----
SX = 13.9
with at(SX, 26.2):
    box(11.4, 1.9, 1.0, RED, .12, .06); box(11.5, 2.0, .14, CREAM, .14, .05, z=.95); box(11.45, 1.95, .1, GOLD, .12, .03, z=.1)
    for i in range(8): box(1.2, .08, .66, RED2, .06, .03, x=-4.95+1.414*i, y=-.94, z=.24)
    for i in range(8): ball(.05, GOLD, -4.95+1.414*i+.42, -1.0, .6, 6)
    with at(z=1.08):
        for x in (-4.3, 0, 4.3):
            with at(x): popper()
        for x, c in ((-2.15, NAVY), (2.15, RED)):
            with at(x): soda(c)
CL = 11.4
with counter(SX, 19.9, -90, CL):
    box(COUNTER_D-.08, CL-.1, 1.56, RED, .3, .06, seg=5); box(COUNTER_D+.02, CL, .2, DARK, .33, .05, seg=5)
    for z in (.34, 1.22): box(COUNTER_D+.01, CL-.02, .09, GOLD, .33, .03, z=z, seg=5)
    counter_top(CREAM, r=.4, ret=False, length=CL)
    for y in (3.3, -2.6):
        with at(-.1, y, COUNTER_H): register('4A4A54')
    for y in (5.1, 1.75, -.6):
        with at(.15, y, COUNTER_H): bucket(1.0)
    for y, c in ((2.35, RED2), (-1.4, NAVY), (-4.0, RED2)):
        with at(.25, y, COUNTER_H): cup(c)
    with at(.3, -4.9, COUNTER_H): reader('DCAE52')
    with at(.05, .75, COUNTER_H):       # 낮은 간식 진열
        box(1.0, 1.5, .1, GOLD, .08, .03)
        for i in range(6): box(.34, .38, .24, (RED2, YEL, NAVY)[i % 3], .06, .04, x=-.22+.44*(i % 2), y=-.48+.48*(i//2), z=.1)

# ---- 표 뽑는 기계 셋 (왼쪽 벽) ----
def kiosk():
    box(1.7, 1.2, .24, DARK, .14, .06)
    box(1.35, .7, 1.5, CREAM, .14, .07, y=.1, z=.2)
    with at(0, .02, 1.6, tilt=-14):
        box(1.62, .55, 1.65, CREAM, .18, .09, seg=4); box(1.36, .06, 1.12, DARK, .1, .02, y=-.27, z=.38)
        box(1.24, .05, 1.0, SCR, .08, .02, y=-.3, z=.44)
        for i in range(3): box(.3, .04, .46, (RED2, YEL, NAVY)[i], .05, .015, x=-.38+.38*i, y=-.33, z=.84)
        box(.7, .04, .16, WHITE, .05, .015, y=-.33, z=.55)
    box(.62, .1, .12, DARK, .03, .03, y=-.27, z=1.2); box(.4, .24, .03, YEL, .02, .01, y=-.36, z=1.24)
    box(1.37, .72, .1, RED, .14, .03, y=.1, z=.42)


for y in (-11.6, -14.6, -17.6):
    with at(-18.4, y, 0, turn=90): kiosk()

# ---- 오락기 둘과 인형 뽑기 (왼쪽 앞) ----
def arcade(c, s):
    side = [(-.75, 0), (.65, 0), (.65, 3.25), (-.15, 3.25), (-.4, 2.85), (-.05, 1.75), (-.75, 1.45)]
    for k in (-.72, .72):
        with at(k, 0, 0, turn=90): slab(side, .14, c, .04)
    box(1.35, 1.1, 1.38, DARK, .06, .04, y=.08); box(1.35, .5, 3.05, DARK, .06, .04, y=.36)
    with at(0, -.42, 1.4, tilt=8):
        box(1.34, .72, .16, NAVY, .06, .04, y=.05)
        tube([(-.35, 0, .14), (-.35, 0, .4)], .04, GREY, 6); ball(.11, RED2, -.35, 0, .46, 10)
        for i in range(3): disc(.09, .08, (YEL, RED2, SCR)[i], .08+.22*i, .02*i, .14, e=.02, seg=10)
    with at(0, .02, 1.72, tilt=-14):
        box(1.28, .1, 1.05, s, .08, .03, z=.05)
        for i in range(3): ball(.1, (RED2, WHITE, NAVY)[i], -.35+.35*i, -.06, .3+.2*(i % 2), 8, 1)
    box(1.32, .3, .34, LITC, .06, .04, y=-.1, z=2.86)
    box(.7, .06, .5, RED2, .06, .02, y=-.49, z=.45)


def claw():
    box(1.9, 1.7, 1.15, RED, .16, .07, seg=4); box(1.94, 1.74, .1, GOLD, .16, .03, z=1.08)
    for sx in (-1, 1):
        for sy in (-1, 1): box(.13, .13, 1.75, GOLD, .05, .03, x=sx*.86, y=sy*.76, z=1.12)
    box(1.7, .06, 1.7, mat('BFE6EF'), .04, .02, y=.76, z=1.14)
    box(1.98, 1.78, .5, RED, .2, .09, z=2.82, seg=4); box(1.1, .06, .26, LITC, .1, .02, y=-.9, z=2.94)
    for i, (x, y) in enumerate(((-.5, -.35), (0, -.42), (.5, -.3), (-.45, .2), (.1, .1), (.55, .25), (-.1, .45))):
        c = (YEL, NAVY, CREAM, RED2, mat('8FC1A9'), YEL, NAVY)[i]
        ball(.26, c, x, y, 1.42, 10); ball(.09, c, x-.17, y, 1.66, 6); ball(.09, c, x+.17, y, 1.66, 6)
    tube([(.2, -.1, 2.84), (.2, -.1, 2.3)], .04, GREY, 6); ball(.12, GREY, .2, -.1, 2.28, 8)
    for a in (0, 120, 240):
        with at(.2, -.1, 2.24, turn=a): tube([(.05, 0, 0), (.2, 0, -.1), (.12, 0, -.28)], .035, GREY, 5)
    box(.62, .1, .5, DARK, .08, .03, x=-.45, y=-.84, z=.2); box(.7, .3, .14, DARK, .06, .04, x=.4, y=-.92, z=.92)
    ball(.09, YEL, .3, -.95, 1.16, 8); disc(.08, .06, RED2, .6, -.95, 1.06, e=.02, seg=10)


for y, c, s in ((-21.2, NAVY, SCR), (-23.6, YEL, LITC)):
    with at(-18.5, y, 0, turn=90): arcade(c, s)
with at(-18.4, -26.1, 0, turn=90): claw()

# ---- 가운데 길고 둥근 소파 ----
with at(-5.0, -14.6):
    w, d = 7.4, 2.9
    box(w-.3, d-.3, .22, GOLD, 1.3, .05, seg=8); box(w, d, .34, CREAM, 1.44, .08, z=.16, seg=8)
    box(w, d, .34, RED, 1.44, .14, z=.46, seg=8)
    loft([(.78, w-1.7, 1.0, .5), (1.5, w-2.1, .62, .31), (1.62, w-2.2, .5, .25)], RED2, 8); box(w-2.1, .5, .1, CREAM, .25, .04, z=1.6, seg=6)
    for s in (-1, 1):
        for i in range(1, 5): tube([(-w/2+1.2+i*(w-2.4)/5, s*.62, .81), (-w/2+1.2+i*(w-2.4)/5, s*1.3, .8)], .025, RED2, 4)

# ---- 둥근 탁자와 통통한 의자 ----
def tub(c):
    disc(.5, .1, GOLD, seg=16); disc(.6, .42, c, z=.08, e=.1, seg=18)
    pts = [(.5*cos(a), .5*sin(a)) for a in [pi*(-.12+1.24*i/10) for i in range(11)]]
    skin([[(x*k, y*k, z) for k, z in ((.84, .4), (.84, 1.02+.14*max(0, y)), (1.02, 1.1+.14*max(0, y)), (1.2, 1.02+.14*max(0, y)), (1.2, .3))] for x, y in pts], c)


def snack_table(x, y, cs, corn_on=True):
    with at(x, y):
        h = cafe.round_table(.82, CREAM, GOLD, .98)
        for i, c in enumerate(cs):
            with at(turn=360*i/len(cs)+20), at(0, 1.6): tub(c)
        with at(0, .12, h): bucket(.72) if corn_on else cup(RED2)


for x, y, cs, k in ((7.2, -11.4, (NAVY, YEL), 1), (14.2, -13.2, (YEL, NAVY, RED2), 0), (6.2, -20.6, (RED2, NAVY, YEL), 1), (14.4, -21.8, (NAVY, YEL), 1),
                    (16.6, 10.2, (NAVY, RED2), 0), (16.6, 4.0, (YEL, NAVY), 1)): snack_table(x, y, cs, k)

# ---- 앞쪽 사진 자리: 필름 통과 딱딱이 ----
with at(-6.0, -23.6):
    disc(3.3, .14, GOLD, seg=44); disc(3.2, .2, RED, e=.05, seg=44); disc(2.75, .215, RED2, e=.01, seg=44)
    with at(-1.15, .5, .2, turn=18), hero():
        box(2.2, 1.0, .3, DARK, .12, .06)
        with at(0, 0, 1.95, tilt=90):
            for z in (-.42, .3):
                disc(1.68, .1, GREY, z=z, e=.03, seg=36)
                for i in range(6):
                    a = 2*pi*i/6
                    disc(.36, .13, DARK, .98*cos(a), .98*sin(a), z-.015, e=.02, seg=14)
                disc(.3, .16, GOLD, z=z-.03, e=.03, seg=16)
            disc(1.4, .66, DARK, z=-.36, seg=30)
    with at(1.35, -.5, .2, turn=18):
        box(2.3, .8, .22, DARK, .1, .05)
        box(2.3, .2, 1.45, DARK, .1, .05, z=.2)
        for z in (.72, 1.12): box(2.0, .03, .05, WHITE, .02, .01, y=-.11, z=z)
        for x in (-.35, .4): box(.05, .03, .42, WHITE, .02, .01, x=x, y=-.11, z=.74 if x < 0 else .3)
        for t, z in ((0, 1.68), (-13, 1.98)):
            with at(-1.12, 0, z, lean=t):
                box(2.3, .22, .28, DARK, .06, .04, x=1.12)
                for i in range(4):
                    with at(.32+.54*i, -.115, .01): slab([(0, 0), (.2, 0), (.34, .26), (.14, .26)], .03, WHITE, .008)

# ---- 포스터 판과 금색 줄 기둥 ----
def poster(k):
    box(1.5, .8, .16, DARK, .1, .04); box(1.6, .22, 2.5, DARK, .12, .05, z=.14)
    box(1.36, .05, 2.2, (SCR, LITC)[k % 2], .06, .02, y=-.11, z=.3)
    with at(0, -.15, 0):
        if k % 2: slab([(-.6, .4), (.6, .4), (.6, .95), (.15, 1.3), (-.25, .95), (-.6, 1.15)], .03, RED2, .01); slab([(.3*cos(2*pi*i/16)+.15, .3*sin(2*pi*i/16)+1.85) for i in range(16)], .03, YEL, .01)
        else: slab([(-.6, .4), (.6, .4), (.6, 1.0), (0, .8), (-.6, 1.2)], .03, NAVY, .01); slab(smooth([(-.1, 1.5), (.3, 1.7), (.35, 2.1), (.1, 2.3), (.18, 1.95), (0, 1.7)], 2), .03, WHITE, .01)


for i, (x, y) in enumerate(((9.4, 1.0), (11.8, 1.0))):
    with at(x, y): poster(i)
with at(7.2, 9.0, 0, turn=35): poster(1)
with at(7.2, 14.4, 0, turn=35): poster(0)


def rope(p, q):
    for x, y in (p, q):
        disc(.24, .08, GOLD, x, y, seg=14); disc(.055, 1.15, GOLD, x, y, .05, seg=8); ball(.12, GOLD, x, y, 1.24, 10)
    tube([(p[0]+(q[0]-p[0])*i/8, p[1]+(q[1]-p[1])*i/8, 1.08-.32*sin(pi*i/8)) for i in range(9)], .06, RED, 6)


for x in (10.0, 12.6, 15.9, 18.5): rope((x, 13.2), (x, 16.6))       # 매점 줄 둘

# ---- 영화관 입구 간판 ----
sign(rr(2.7, .92, .3, 4), GOLD, CREAM, RED)
with piece(2), at(*SIGN, turn=45):
    for i in range(9):        # 둘레 전구
        for z in (1.65-.02, 1.65+.94): ball(.055, LITC, -1.12+.28*i, 0, z, 6)
    slab([(x+0, z+1.65+1.24) for x, z in smooth([(.3*(1 if i % 2 == 0 else .55)*cos(pi/2+pi*i/5), .3*(1 if i % 2 == 0 else .55)*sin(pi/2+pi*i/5)) for i in range(10)], 2)], .16, YEL, .04)


def ground():
    a, b = mat('F3E6CD'), mat('EBDABB')
    for x0, x1, y0, y1 in ((-19.68, 19.68, -27.58, -.02), (-1.55, 19.68, 0, 27.58)):
        w, d = x1-x0, y1-y0
        box(w, d, FLOOR_H, mat('D8BE93'), .05, .02, (x0+x1)/2, (y0+y1)/2)
        n, m = round(w/2.3), round(d/2.3)
        kx, ky = (w-.5)/n, (d-.5)/m
        for c in (0, 1): quads([(x0+.25+kx*(i+.5), y0+.25+ky*(j+.5), kx-.05, ky-.05) for i in range(n) for j in range(m) if (i+j) % 2 == c], (a, b)[c], FLOOR_H+.012)
    z = FLOOR_H+.024       # 빨간 길
    for k, c, u in ((0, GOLD, 0), (.16, RED, .008), (.42, RED2, .016)):
        w = 3.6-2*k
        quads([((-19.3+HX+1.8-k+0)/2+k/2, -4.6, HX+1.8-k+19.3-k, w), (HX, (-4.6+1.8-k+26.6-k)/2, w, 26.6-k+4.6-1.8+k)], c, z+u)


finish('cinema_lobby', limit=95000, floor=ground)
