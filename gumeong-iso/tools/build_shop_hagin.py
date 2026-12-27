"""하긴다조아 (최고급): 아이스크림 궁전. 왕관을 쓴 커다란 아이스크림 통으로 붉은 융단이 이어지고 금 숟가락이 양옆을 지킨다."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *

WINE, DEEP, GOLD, IVORY = mat('8E2438'), mat('6A1A2B'), mat('DDB054', METAL), mat('FBF1DF')
VAN, CHOC, BERRY, MINT, CONE = mat('FFF1CE'), mat('7A4630'), mat('F0A0AF'), mat('A9DBC0'), mat('D9A15F')


def scoop(r, c, seg=14):
    ball(r, c, 0, 0, r*.75, seg, .95)
    lathe([(r*.9, r*.3)]+[(r*(1.08+.07*(i % 2)), r*(.2+.06*i)) for i in range(4)]+[(r*.85, r*.5)], c, seg)


def crown(r, gems):
    lathe([(r*.98, 0), (r*1.03, .03), (r*1.03, r*.28), (r*.98, r*.32), (r*.88, r*.28), (r*.88, .02)], GOLD, 20)
    for i in range(6):
        a = 2*pi*i/6
        x, y = r*.95*cos(a), r*.95*sin(a)
        tube([(x, y, r*.2), (x*1.1, y*1.1, r*.62), (x*1.16, y*1.16, r*.95)], [r*.2, r*.13, r*.04], GOLD, 8)
        ball(r*.11, gems[i % len(gems)], x*1.17, y*1.17, r*1.02, 8)
        b = a+pi/6
        ball(r*.09, gems[(i+1) % len(gems)], r*1.04*cos(b), r*1.04*sin(b), r*.16, 8)
    ball(r*.82, WINE, 0, 0, r*.3, 14, .5)


def cup(r, color):
    """작은 아이스크림 잔"""
    lathe([(r*.55, 0), (r*.5, .03), (r*.1, .07), (r*.1, r*.7), (r*.75, r*1.0), (r, r*1.55), (r*.9, r*1.55), (.01, r*1.3)], GOLD, 14)
    ball(r*.8, color, 0, 0, r*1.65, 10)


L = 3.0
with counter(-2.35, -1.55, 0, L):
    box(COUNTER_D-.05, L-.05, 1.56, WINE, .22, seg=5)
    for z in (0, 1.42): box(COUNTER_D+.03, L+.03, .13, GOLD, .25, z=z, seg=5)
    with at(COUNTER_D/2-.02, 0, 0, turn=90):
        for x in (-.9, 0, .9):
            frame(.72, .84, .035, GOLD, .16, y=-.03, z=.8, x=x)
            ball(.1, GOLD, x, -.03, .8, 10, 1.4)
    counter_top(IVORY, r=.28, ret=False, length=L)
    with at(-.1, -.1, COUNTER_H): register('DDB054')
    with at(.32, -.98, COUNTER_H): reader('DDB054')
    for x, y, c in ((.25, .75, BERRY), (-.2, .95, VAN), (.25, 1.15, MINT)):
        with at(x, y, COUNTER_H): cup(.19, c)

# 무대: 왕관 쓴 아이스크림 통
S = (1.3, 1.5)
with at(*S):
    t = stage(2.05, IVORY, GOLD, WINE)
    with at(z=t), hero():
        lathe([(.86, 0), (.94, .05), (1.24, 1.55), (1.32, 1.58), (1.32, 1.74), (1.2, 1.76), (1.14, 1.6), (.01, 1.6)], IVORY, 32)
        lathe([(.965, .22), (.985, .22), (1.05, .5), (1.03, .5)], GOLD, 32)
        lathe([(1.075, .62), (1.1, .62), (1.24, 1.32), (1.21, 1.32)], WINE, 32)
        with at(turn=45):
            with at(0, -1.17, .97, tilt=-11): slab([(.5*cos(2*pi*i/20), .27*sin(2*pi*i/20)) for i in range(20)], .12, GOLD, .03); slab([(.41*cos(2*pi*i/20), .19*sin(2*pi*i/20)) for i in range(20)], .16, IVORY, .02)
        for x, y, z, r, c in ((.52, -.42, 1.5, .62, VAN), (-.5, -.5, 1.5, .6, BERRY), (.45, .5, 1.5, .6, MINT), (-.5, .45, 1.5, .6, CHOC), (0, -.02, 2.02, .7, CHOC)):
            with at(x, y, z): scoop(r, c, 14)
        lathe([(.62, 2.72), (.72, 2.62), (.66, 2.95), (.4, 3.14), (.01, 3.18)], VAN, 18)
        for i in range(7):
            a = 2*pi*i/7
            tube([(.6*cos(a), .6*sin(a), 2.8), (.68*cos(a), .68*sin(a), 2.6-.14*(i % 3))], [.13, .1], VAN, 7)
        with at(0, 0, 3.02, lean=8): crown(.62, (BERRY, MINT))
        # 금 숟가락 기둥
        for a in (-20, 110):
            with at(1.62*cos(radians(a)), 1.62*sin(radians(a)), 0, turn=45):
                disc(.2, .1, GOLD, seg=14)
                tube([(0, 0, .05), (0, 0, 1.9)], [.09, .07], GOLD, 10)
                with at(0, 0, 2.35): lathe([(.05, -.55), (.24, -.3), (.31, 0), (.25, .32), (.01, .5)], GOLD, 14)
# 붉은 융단과 금 줄 기둥
with at(3.8, S[1]):
    box(1.2, 1.7, .05, GOLD, .05, .015); box(1.2, 1.5, .065, WINE, .04, .015)
    for s in (-1, 1):
        for x in (-.2, .45):
            disc(.17, .07, GOLD, x, s*1.02, seg=14); disc(.05, .95, GOLD, x, s*1.02, .05, seg=8); ball(.1, GOLD, x, s*1.02, 1.05, 10)
        tube([(-.2+.65*i/8, s*1.02, .9-.2*sin(pi*i/8)) for i in range(9)], .06, WINE, 8)


def armchair(c):
    """등받이가 감싸는 둥근 의자. 앞면 -y"""
    for sx in (-1, 1):
        for sy in (-1, 1): disc(.07, .2, GOLD, sx*.3, sy*.28, seg=8)
    disc(.52, .3, c, z=.17, e=.08, seg=20)
    disc(.42, .14, IVORY, z=.44, e=.06, seg=18)
    rows = []       # 둥글게 감싸는 통짜 등받이
    for i in range(13):
        a = pi*(-.12+1.24*i/12)
        top = .72+.42*max(0, sin(a))**.8
        rows.append([(q*cos(a), q*sin(a), z) for q, z in ((.38, .3), (.38, top-.1), (.42, top-.02), (.5, top), (.58, top-.02), (.63, top-.1), (.63, .3), (.58, .22), (.44, .22))])
    skin(rows, c)
    for r in (rows[0], rows[-1]):
        x, y = sum(p[0] for p in r)/9, sum(p[1] for p in r)/9
        lathe([(.02, .22), (.12, .24), (.13, .34), (.13, .6), (.1, .69), (.02, .72)], c, 10, x, y)


# 손님 자리 둘
for x, y, t, cs in ((.1, -2.95, 0, (BERRY, VAN)), (2.85, -2.35, 0, (CHOC, MINT))):
    with at(x, y, 0, turn=t):
        h = tea_table(.56, .85, IVORY, GOLD)
        with at(-.18, .08, h): cup(.2, cs[0])
        with at(.22, -.08, h): cup(.2, cs[1])
        for s in (-45, 135):
            with at(turn=s):
                with at(0, 1.08): armchair(WINE)

crest = [(4.5, 4.5), (3.6, 4.5)]+[(2.35+1.0*cos(pi*i/10), 4.5+.55*sin(pi*i/10)) for i in range(0, 11)]+[(-.2, 4.5)]+[(-2.35+1.75*cos(pi*i/12), 4.6+.75*sin(pi*i/12)) for i in range(0, 13)]+[(-4.5, 4.5)]
def wall():
    back_wall(DEEP, GOLD, WINE, crest)
    wall_sign([(1.0, -.42), (1.12, -.2), (1.0, 0), (1.12, .2), (1.0, .42), (.6, .42), (.35, .6), (-.35, .6), (-.6, .42), (-1.0, .42), (-1.12, .2), (-1.0, 0), (-1.12, -.2), (-1.0, -.42)], GOLD, IVORY)
    with at(-2.35, 4.12, 4.5): crown(.3, (BERRY,))
    for x in (.45, 1.85, 3.2):
        for z in (1.35, 2.35):       # 누빈 벽 단추
            for k in (-.3, .3): ball(.05, GOLD, x+k, 4.27, z, 8)


finish('hagin', floor=lambda: floor(DEEP, [IVORY, mat('F0DFC4')], 6, GOLD), wall=wall)
