"""카페 매장 공용 부품. 앞면은 -y, 밑면 가운데가 원점"""
from shop_kit import *

COFFEE, CREAM, STEEL, DARK = mat('6B4128'), mat('FFF6E4'), mat('B9BEC2', METAL), mat('3B3634')
CHERRY = mat('DB4A4F')


def cake(color, icing, r=.24, h=.24):
    lathe([(r*.92, 0), (r, .02), (r, h*.8)], color, 14)
    lathe([(r*1.02, h*.68), (r*1.08, h*.76), (r*1.04, h), (r*.9, h*1.1), (.01, h*1.12)], icing, 14)
    ball(r*.3, CHERRY, 0, 0, h*1.22, 6)


def mug(color, s=1, saucer=True):
    with at(size=s):
        if saucer: disc(.25, .04, color, e=.015, seg=14)
        lathe([(.1, .04), (.16, .08), (.18, .26), (.155, .26), (.15, .21), (.01, .21)], color, 12)
        disc(.15, .02, COFFEE, z=.2, e=.005, seg=12)
        tube([(.16, 0, .22), (.26, 0, .2), (.26, 0, .12), (.15, 0, .1)], .025, color, 5)


def paper_cup(s, body, sleeve, lid, straw=None):
    """뚜껑 있는 종이컵. s 는 높이"""
    lathe([(s*.24, 0), (s*.27, s*.02), (s*.34, s*.8), (s*.3, s*.8)], body, 28 if s > 1 else 14)
    lathe([(s*.288, s*.2), (s*.302, s*.2), (s*.34, s*.6), (s*.325, s*.6)], sleeve, 28 if s > 1 else 14)
    lathe([(s*.34, s*.78), (s*.375, s*.79), (s*.375, s*.85), (s*.33, s*.87), (s*.32, s*.96), (s*.29, s*.985), (.01, s*.97)], lid, 28 if s > 1 else 14)
    if straw is not None: tube([(s*.1, 0, s*.95), (s*.13, 0, s*1.18), (s*.24, 0, s*1.24)], s*.032, straw, 8)


def machine(color, cups=CREAM, row=(-.42, -.14, .14, .42)):
    """커피 기계. 손잡이 쪽이 -y"""
    box(1.35, .8, .14, STEEL, .08, .03)
    box(1.35, .42, .8, color, .1, .05, y=.18, z=.1)
    box(1.42, .84, .3, color, .12, .06, z=.72)
    box(1.2, .03, .14, STEEL, .03, .01, y=-.42, z=.8)
    for x in (-.35, .35):
        disc(.13, .12, STEEL, x, -.16, .61, seg=12)
        tube([(x, -.2, .63), (x, -.52, .6)], .045, DARK, 6)
        with at(x, -.16, .13): mug(cups, .8, False)
    for x in row:
        with at(x, .05, 1.0): mug(cups, .62, False)


def grinder(color):
    box(.36, .4, .5, color, .1, .04)
    lathe([(.08, .48), (.22, .82), (.23, .86), (.15, .88), (.01, .9)], COFFEE, 14)


def case(w, body, trim, cakes, shelves=2, d=1.05, base=.45):
    """유리 없이 뼈대만 있는 케이크 진열장 (안이 잘 보이게). 앞면 -y. 높이를 돌려준다"""
    box(w, d, base, body, .1, .04)
    box(w+.05, d+.05, .09, trim, .12, .03, z=base-.04)
    step = .58
    top = base+step*shelves+.02
    for k in range(shelves):
        z = base+.05+step*k
        dy = .12*k
        if k: box(w-.1, d-.3, .06, CREAM, .05, .02, y=dy, z=z-.06)
        n = max(2, round((w-.2)/.62))
        for i in range(n):
            with at(-(w-.2)/2+(w-.2)*(i+.5)/n, dy-.08, z): cake(*cakes[(i+k) % len(cakes)])
    box(w, .08, step*shelves, mat('DCECF3', GLOSS), .03, .02, y=d/2-.06, z=base+.04)
    for s in (-1, 1):
        tube(flow([(s*(w/2-.05), -d/2+.06, base), (s*(w/2-.05), -d/2+.12, base+step*shelves*.6), (s*(w/2-.05), -d/2+.38, top), (s*(w/2-.05), d/2-.06, top)], 3), .045, trim, 7)
    box(w, d*.52, .08, trim, .05, .03, y=d*.2, z=top-.03)
    return top+.05


def round_table(r, top, leg, h=1.0):
    disc(r*.5, .08, leg, seg=18)
    disc(.09, h-.1, leg, z=.05, seg=10)
    disc(r, .12, top, z=h-.12, e=.05, seg=26)
    return h


def chair(color, leg, back=True):
    """동글동글한 의자. 앉는 쪽 앞이 -y"""
    for sx in (-1, 1):
        for sy in (-1, 1): tube([(sx*.3, sy*.28, .025), (sx*.22, sy*.2, .52)], .05, leg, 6)
    disc(.42, .18, color, z=.48, e=.07, seg=18)
    if back:
        tube([(.4*cos(a), .4*sin(a), .92) for a in [pi*(.02+.96*i/8) for i in range(9)]], [.13]+[.17]*7+[.13], color, 8)
        for s in (-1, 1): tube([(s*.3, .24, .55), (s*.3, .27, .9)], .07, color, 6)


def booth(w, fabric, base, piping=None):
    """등받이 높은 다방 의자. 앞면 -y"""
    box(w, .95, .3, base, .08, .03)
    box(w-.04, .95, .32, fabric, .16, .1, z=.28, seg=4)
    n = max(2, round(w/.42))
    k = (w-.06)/n
    box(w-.02, .26, 1.45, base, .08, .04, y=.42)
    for i in range(n): box(k+.02, .26, 1.0, fabric, .12, .11, x=-(w-.06)/2+k*(i+.5), y=.28, z=.55, seg=3)
