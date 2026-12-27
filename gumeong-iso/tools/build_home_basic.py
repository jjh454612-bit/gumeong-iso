import sys; from pathlib import Path; sys.path.insert(0, str(Path(__file__).parent))
from home_kit import *

LACQUER, PEARL = mat('2B2528', GLOSS), mat('EADFE8', GLOSS)
ROSE, FLORAL = mat('E08A8A', MATTE), mat('FBE9DA', MATTE)


# ---------------- 옛날 단칸방 ----------------
@item(6800)
def najang():
    """자개장: 까만 옻칠에 새와 꽃"""
    legs(2.9, 1.35, .3, LACQUER, .13, .2)
    box(3.0, 1.45, 3.6, LACQUER, .08, .05, z=.2)
    box(3.16, 1.58, .16, LACQUER, .08, .05, z=3.76)
    drawers(1.32, .34, .62, -.74, LACQUER, 1, x=-.7)
    drawers(1.32, .34, .62, -.74, LACQUER, 1, x=.7)
    for s in (-1, 1):
        box(1.36, .07, 2.6, LACQUER, .05, .02, x=s*.7, y=-.74, z=1.06)
        frame(1.18, 2.4, .022, PEARL, .06, y=-.79, z=2.36, x=s*.7)
        for x, z in ((0, 1.5), (-.3, 1.72), (.3, 1.74)):       # 꽃
            for a in range(5): ball(.09, PEARL, s*.7+x+.11*cos(a*2*pi/5), -.785, z+.11*sin(a*2*pi/5), 6)
            ball(.05, GOLD, s*.7+x, -.82, z, 6)
        tube(flow([(s*.7, -.785, 1.6), (s*.78, -.785, 2.1), (s*.6, -.785, 2.6)]), .025, PEARL, 5)
        with at(s*.66, -.79, 2.75, lean=s*20):                  # 새
            ball(.17, PEARL, 0, 0, 0, 8, .62)
            ball(.09, PEARL, s*.17, 0, .12, 6)
            tube([(-s*.1, 0, 0), (-s*.45, 0, -.2)], [.08, .02], PEARL, 5)
        ball(.08, GOLD, s*.12, -.82, 2.2, 8)


@item(4500)
def bedding():
    """개어 놓은 이불과 베개"""
    for i, (z, c) in enumerate(((0, LINEN), (.42, FLORAL), (.84, FLORAL))):
        box(3.1-.1*i, 2.3-.08*i, .46, c, .24, .2, z=z, seg=4)
    for i, (x, y) in enumerate(((-1.1, -.6), (-.2, -.75), (.9, -.5), (.5, .5), (-.8, .5), (1.2, .4))):
        for a in range(5): ball(.1, ROSE, x+.12*cos(a*2*pi/5), y+.12*sin(a*2*pi/5), 1.26, 6, .5)
        ball(.07, BUTTER, x, y, 1.3, 6, .6)
    with at(.1, .2, 1.32, 8): box(1.8, 1.0, .42, WHITE, .3, .2, seg=4)


@item(2300)
def bapsang():
    """둥근 밥상"""
    for a in range(4): disc(.1, .7, WOOD_D, .85*cos(pi/4+a*pi/2), .85*sin(pi/4+a*pi/2), seg=10)
    disc(1.4, .16, mat('8A5638', GLOSS), z=.66, e=.06, seg=32)
    disc(.3, .16, WHITE, -.45, -.2, .82, seg=16)
    disc(.3, .16, WHITE, .5, .25, .82, seg=16)
    ball(.24, WHITE, .5, .25, .95, 10, .6)


@item(1200)
def cushion():
    """방석"""
    box(1.5, 1.5, .24, mat('F1D9C2', MATTE), .3, .11, seg=4)
    ball(.08, ROSE, 0, 0, .23, 8, .5)


@item(3800)
def crt():
    """다리 달린 브라운관 텔레비전. 화면 -y"""
    for sx in (-1, 1):
        for sy in (-1, 1): tube([(sx*.62, sy*.4, .8), (sx*.8, sy*.52, .02)], [.1, .06], WOOD_D, 8)
    box(2.0, 1.4, 1.5, mat('9A6240'), .14, .07, z=.76)
    box(1.4, .1, 1.2, BLACK, .12, .04, x=-.2, y=-.7, z=.91)
    box(1.22, .1, 1.0, mat('9FC6CE', GLOSS), .24, .045, x=-.2, y=-.73, z=1.01)
    for z in (1.85, 1.5):
        with at(.74, -.72, z, tilt=90): disc(.12, .1, CREAM, seg=14)
    for i in range(3): box(.28, .05, .05, BLACK, .02, .01, x=.74, y=-.71, z=1.0+.12*i)
    ball(.16, BLACK, 0, .1, 2.28, 10, .7)
    for s in (-1, 1): tube([(0, .1, 2.3), (s*.6, .1, 3.0)], .025, STEEL, 6)


@item(4800)
def fan():
    """파란 선풍기. 바람 -y"""
    b = mat('5C9FCB')
    box(1.0, 1.0, .22, b, .2, .07, seg=4)
    disc(.1, 1.0, WHITE, z=.18, seg=12)
    with at(0, 0, 1.6, tilt=90):
        disc(.24, .5, b, z=-.36, seg=16)
        for z in (-.02, .3): tube([(.72*cos(i*pi/12), .72*sin(i*pi/12), z) for i in range(24)], .035, b, 6, True)
        for a in range(10):
            c, s = cos(a*pi/5), sin(a*pi/5)
            tube([(.15*c, .15*s, .36), (.72*c, .72*s, .3)], .018, b, 4)
        for a in range(3):
            with at(turn=a*120): box(.36, .6, .05, SKY, .16, .02, y=.33, z=.12)
        disc(.17, .12, b, z=.3, seg=14)


@item(4800)
def sink_old():
    """작은 싱크대"""
    box(2.8, 1.4, .14, WOOD_D, .06, .03, y=.05)
    box(2.9, 1.5, 1.5, CREAM, .08, .04, z=.12)
    with at(-.52): doors(1.8, .24, 1.26, -.76, WHITE, 2, STEEL)
    for i in range(3):
        box(.98, .07, .38, WHITE, .05, .02, x=.9-.02, y=-.76, z=.24+.43*i)
        tube([(.74, -.84, .45+.43*i), (1.02, -.84, .45+.43*i)], .03, STEEL, 6)
    box(3.0, 1.6, .14, STEEL, .06, .03, z=1.62)
    box(1.3, .95, .04, mat('8D959C', METAL), .2, .015, x=-.55, y=-.08, z=1.75, seg=4)
    tube(flow([(-.55, .6, 1.74), (-.55, .6, 2.3), (-.55, .3, 2.45), (-.55, .06, 2.25)]), .06, STEEL, 8)
    for i in range(4): box(.9, .07, .03, mat('A8AFB5', METAL), .02, .01, x=.85, y=-.4+.26*i, z=1.755)


@item(5300)
def wallclock():
    """괘종시계 (벽에 건다, 뒷면이 원점)"""
    slab([(-.45, 0), (.45, 0), (.45, .15), (.6, .3), (.6, 1.6), (.35, 1.95), (0, 2.1), (-.35, 1.95), (-.6, 1.6), (-.6, .3), (-.45, .15)], .34, WOOD_D, .05, -.18)
    with at(0, -.35, 1.35, tilt=90):
        disc(.46, .06, GOLD, seg=24)
        disc(.4, .08, WHITE, seg=24)
    tube([(0, -.45, 1.35), (0, -.45, 1.65)], .025, BLACK, 5)
    tube([(0, -.45, 1.35), (.2, -.45, 1.42)], .03, BLACK, 5)
    box(.66, .04, .56, mat('4E3022'), .05, .01, y=-.35, z=.24)
    tube([(0, -.39, .8), (.06, -.39, .42)], .02, GOLD, 5)
    ball(.12, GOLD, .06, -.4, .38, 10)


@item(2400)
def shoes():
    """현관 신발 세 켤레"""
    for x, c in ((-.85, WOOD), (0, BLACK), (.85, WHITE)):
        for s in (-1, 1):
            loft([(0, .24, .62, .11, x+s*.16, 0), (.1, .26, .64, .12, x+s*.16, 0), (.17, .2, .4, .09, x+s*.16, -.1)], c, 3)


# ---------------- 침대 ----------------
def bed(w, d, wood, sheet, cover, band, head=2.2, pillows=2, tufted=False):
    legs(w, d, .3, wood, .13, .2)
    box(w, d, .4, wood, .12, .06, z=.24)
    box(w-.16, d-.24, .5, WHITE, .24, .14, y=-.02, z=.56, seg=4)
    box(w, .26, head, wood, .16, .08, y=d/2-.12, z=.2, seg=4)
    if tufted:
        slab([(-w/2-.1, .3), (w/2+.1, .3), (w/2+.1, 2.3), (w*.3, 2.75), (0, 2.95), (-w*.3, 2.75), (-w/2-.1, 2.3)], .34, sheet, .1, d/2-.2)
        for i in range(5):
            for j in range(2+(i % 2)): ball(.06, GOLD, (i-2)*w*.19, d/2-.38, 1.45+.45*j+(0 if i % 2 else .22), 6)
    k = d*.62
    box(w+.06, k, .3, cover, .2, .12, y=-d/2+k/2+.02, z=.86, seg=4)
    box(w+.1, .62, .33, sheet, .2, .1, y=-d/2+k-.2, z=.87, seg=4)
    box(w+.1, .9, .33, band, .2, .1, y=-d/2+k*.42, z=.87, seg=4)
    pw = (w-.5)/pillows
    for i in range(pillows):
        with at(-(w-.5)/2+pw*(i+.5), d/2-.85, 1.0, tilt=-14): box(pw-.12, .95, .4, sheet, .26, .18, seg=4)


@item(4800)
def bed_single(): bed(2.7, 4.6, WOOD, LINEN, PINK_L, BUTTER, pillows=1)


@item(4500)
def bed_double(): bed(4.2, 4.8, WOOD, LINEN, BUTTER, PINK_L)


@item(6800)
def bed_king(): bed(5.0, 5.4, mat('C9A27C'), LINEN, mat('F0D9BC', MATTE), mat('E6C39C', MATTE), tufted=True)


@item(4200)
def bed_navy(): bed(3.0, 4.8, WOOD, LINEN, NAVY, mat('E2B65E', MATTE), pillows=1, head=2.4)


@item(9000)
def bed_round():
    """둥근 침대"""
    disc(2.9, .5, NAVY_D, z=.1, e=.12, seg=40)
    disc(2.75, .55, WHITE, z=.5, e=.2, seg=40)
    skin([[(r*cos(pi+i*pi/24)*1.0, r*sin(pi+i*pi/24)+.35, z) for i in range(25)]+[(r*.98, .35, z), (-r*.98, .35, z)] for r, z in ((2.82, .72), (2.86, .95), (2.7, 1.13))], NAVY)
    box(5.3, .8, .18, mat('E2B65E', MATTE), .1, .07, y=-.35, z=1.02)
    rows = []
    for r, z in ((2.72, .3), (3.0, .35), (3.02, 2.0), (2.95, 2.3), (2.8, 2.3), (2.72, 2.0)):
        rows.append([(r*cos(radians(28+i*124/20)), r*sin(radians(28+i*124/20)), z+(.35*sin(pi*i/20) if z > 1 else 0)) for i in range(21)])
    skin([[rows[k][i] for k in range(6)] for i in range(21)], LINEN)
    for x, c, t in ((-1.0, LINEN, 14), (1.0, LINEN, -14), (0, mat('E2B65E', MATTE), 0)):
        with at(x, 1.75-abs(x)*.25, 1.05, t, tilt=-25): box(1.5 if x else 1.0, .8, .4, c, .26, .18, seg=4)


# ---------------- 수납, 책상 ----------------
@item(2700)
def nightstand():
    legs(1.3, 1.2, .3, WOOD, .07, .14)
    box(1.35, 1.2, .95, WOOD, .08, .04, z=.24)
    drawers(1.14, .3, .8, -.62, WOOD_L, 2)
    lamp(1.19)


@item(2700)
def lamp_floor():
    disc(.5, .1, GOLD, seg=24)
    disc(.055, 2.9, GOLD, z=.08, seg=10)
    lathe([(.42, 3.55), (.66, 2.7), (.62, 2.7), (.4, 3.5)], GLOW, 24)


def cupboard(w, h, wood, front, n, d=1.45, base=.75):
    legs(w, d, .3, wood, .1, .18)
    box(w, d, h-.4, wood, .1, .05, z=.24)
    box(w+.14, d+.1, .16, wood, .08, .05, z=h-.18)
    drawers(w/2-.12, .34, base-.1, -d/2-.01, front, 1, x=-w/4)
    drawers(w/2-.12, .34, base-.1, -d/2-.01, front, 1, x=w/4)
    doors(w-.16, .34+base, h-.66-base, -d/2-.01, front, n)


@item(2700)
def wardrobe(): cupboard(2.7, 4.0, WOOD, WOOD_L, 2)


@item(4800)
def wardrobe_big(): cupboard(5.0, 4.3, WOOD, CREAM, 4, 1.6)


@item(5400)
def wardrobe_open():
    """옷이 걸린 열린 옷장"""
    w, h, d = 4.2, 4.2, 1.5
    box(w, .12, h-.1, WOOD, .04, .03, y=d/2-.07)
    for x in (-w/2+.08, 0, w/2-.08): box(.16, d, h-.1, WOOD, .05, .03, x=x)
    for z in (.02, h-.3): box(w-.2, d-.06, .18, WOOD, .06, .04, z=z)
    for x in (-1.02, 1.02):
        box(1.92, d-.1, .12, WOOD, .04, .03, x=x, z=1.1)
        tube([(x-.92, 0, 3.6), (x+.92, 0, 3.6)], .05, GOLD, 8)
        box(1.5, 1.0, .45, WOOD_L if x < 0 else LINEN, .1, .05, x=x, y=-.1, z=.2)
        for i, c in enumerate((NAVY, LINEN, SAGE, PINK, BUTTER, WHITE)):
            loft([(1.6-.15*(i % 2), .24, 1.0, .1, x-.75+.3*i, 0), (3.1, .22, .95, .1, x-.75+.3*i, 0), (3.5, .12, .3, .05, x-.75+.3*i, 0)], c, 2)


@item(4800)
def bookcase():
    w, h, d = 2.4, 3.9, 1.0
    box(w, .12, h, WOOD, .04, .03, y=d/2-.06)
    for s in (-1, 1): box(.16, d, h, WOOD, .05, .03, x=s*(w/2-.08))
    for z in (.02, 1.25, 2.1, 2.95, h-.16): box(w-.2, d-.08, .14, WOOD, .04, .03, z=z)
    doors(w-.3, .16, 1.06, -d/2+.02, WOOD_L)
    tone = (NAVY, SAGE, PINK, BUTTER, CREAM, SKY)
    for j, z in enumerate((1.39, 2.24, 3.09)):
        for i in range(4+j % 2): box(.24, .62, .5+.05*((i+j) % 3), tone[(i*2+j) % 6], .04, .02, x=-.86+.28*i+(.5 if j == 1 else 0), z=z)
    ball(.2, LEAF, .75, 0, 1.75, 8)
    disc(.16, .24, POT, .75, 0, 1.39, seg=12)


@item(4800)
def desk():
    """책상, 의자, 스탠드"""
    with at(0, .75):
        legs(3.2, 1.5, 1.4, WOOD, .09, .14)
        box(3.3, 1.6, .15, WOOD, .08, .04, z=1.36)
        box(1.0, 1.3, .5, WOOD_L, .06, .03, x=1.0, z=.88)
        tube([(.86, -.7, 1.12), (1.14, -.7, 1.12)], .03, GOLD, 6)
        box(1.0, .7, .06, mat('4A4F5A'), .05, .02, x=-.1, y=-.15, z=1.51)
        with at(-.1, .24, 1.54, tilt=-14): box(1.0, .06, .68, mat('4A4F5A'), .05, .02); box(.88, .04, .56, SKY, .03, .01, y=-.03, z=.06)
        with at(-1.2, .3): lamp(1.5, .28, .85)
    chair(-.1, -.75, 180)


@item(4800)
def vanity():
    """화장대와 의자"""
    with at(0, .6):
        legs(2.5, 1.2, 1.3, WOOD, .08, .14)
        box(2.6, 1.3, .15, WOOD, .08, .04, z=1.3)
        box(2.4, 1.15, .4, WOOD_L, .06, .03, z=.92)
        for x in (-.6, .6): knob(x, 1.12, -.62)
        with at(0, .45, 2.45, tilt=90):
            disc(.85, .1, WOOD, seg=32)
            disc(.75, .13, MIRROR, seg=32)
        tube([(0, .5, 1.4), (0, .5, 1.7)], .07, WOOD, 8)
        disc(.12, .3, PINK, -.85, 0, 1.45, seg=12)
        disc(.1, .2, GOLD, .85, -.1, 1.45, seg=12)
    with at(0, -.75):
        legs(1.1, .9, .7, WOOD, .07, .12)
        box(1.15, .95, .24, PINK, .2, .1, z=.68, seg=4)


@item(3000)
def tv():
    """텔레비전과 낮은 장. 화면 -y"""
    legs(3.4, .95, .24, WOOD, .08, .14)
    box(3.5, 1.05, .72, WOOD, .08, .04, z=.18)
    for s in (-1, 1): box(1.6, .07, .52, WOOD_L, .05, .02, x=s*.84, y=-.53, z=.28); knob(s*.2, .54, -.6)
    box(1.0, .55, .07, BLACK, .08, .02, y=.05, z=.9)
    box(.3, .14, .4, BLACK, .04, .02, y=.1, z=.94)
    box(2.9, .14, 1.7, BLACK, .08, .04, y=.05, z=1.24)
    box(2.72, .04, 1.52, mat('7FB2C4', GLOSS), .04, .01, y=-.03, z=1.33)


@item(2700)
def shoecase():
    """현관 신발장"""
    box(4.2, 1.1, 2.0, WOOD, .08, .04)
    box(4.36, 1.2, .14, WOOD_L, .08, .04, z=1.98)
    doors(4.0, .14, 1.76, -.57, CREAM, 4)


@item(2700)
def bench():
    legs(2.6, 1.0, .6, WOOD, .08, .14)
    box(2.7, 1.05, .14, WOOD, .08, .04, z=.55)
    box(2.6, 1.0, .24, LINEN, .16, .1, z=.66, seg=4)


@item(6800)
def chandelier():
    """천장 등. 원점 높이가 바닥이고 4.4 위에 떠 있다"""
    disc(.05, 1.0, GOLD, z=4.9, seg=8)
    ball(.2, GOLD, 0, 0, 4.85, 12)
    for a in range(6):
        c, s = cos(a*pi/3), sin(a*pi/3)
        tube(flow([(0, 0, 4.85), (.45*c, .45*s, 4.55), (.95*c, .95*s, 4.75)]), .045, GOLD, 6)
        lathe([(.14, 4.78), (.22, 5.0), (.2, 5.2), (.1, 5.22)], GLOW, 10, .95*c, .95*s)


@item(3000)
def lift():
    """집 안으로 바로 열리는 엘리베이터. 문 -y"""
    box(4.6, 3.0, 5.2, CREAM, .1, .06)
    box(3.0, .1, 4.1, GOLD, .08, .03, y=-1.5, z=.02)
    for s in (-1, 1): box(1.3, .1, 3.8, STEEL, .03, .02, x=s*.67, y=-1.56, z=.04)
    box(1.0, .08, .34, BLACK, .08, .02, y=-1.52, z=4.4)
    ball(.09, GLOW, 0, -1.56, 4.57, 8)
    box(.3, .08, .6, GOLD, .06, .02, x=1.85, y=-1.52, z=1.7)
    ball(.08, GLOW, 1.85, -1.57, 2.1, 8)


run()
