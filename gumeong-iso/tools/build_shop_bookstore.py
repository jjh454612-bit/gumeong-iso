"""서점 (큰 매장 13×9칸): 앞 왼쪽 계산대, 앞 오른쪽 책 진열, 안쪽은 책 읽는 자리. 가운데 안쪽에 커다란 책이 선 계단 자리."""
import sys, random
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *
import shop_cafe as cafe

W, D, GX = 39.4, 27.4, -3.5
big(W, D, GX, -1)
random.seed(7)
WOOD, WOOD2, DARKW, LIGHTW = mat('B57F4E'), mat('A16C3E'), mat('7C5030'), mat('D9AE7C')
CREAM, IVORY, GREEN, GREEN2 = mat('F6EBD6'), mat('E9D9BC'), mat('2F6F50'), mat('3F8A64')
GOLD, STONE, PAPER, LAMP = mat('D9A548', METAL), mat('EFE4CE'), mat('FFF9EC'), mat('FFE7AE', LIT)
POT, LEAF = mat('E2C7A4'), mat('5E9A57')
BOOKS = [mat(c) for c in ('C9594B', '3F7F86', 'E0A548', '4E8B63', 'D98F76', '51618F', 'EADBB8', '8E5A6E')]


def block(w, d, h, c, x=0, y=0, z=0):
    """책처럼 작은 것: 모서리를 깎지 않은 상자 (밑면 없음)"""
    m = _stack_top()
    v = [bm.verts.new(m @ Vector((x+a*w/2, y+b*d/2, z+k*h))) for k in (0, 1) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for q in ((4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        bm.faces.new([v[i] for i in q]).material_index = c


import shop_kit
def _stack_top(): return shop_kit._stack[-1]


def cover(w, h, c):
    """앞표지가 보이게 세운 책. 앞면 -y"""
    with at(tilt=-12):
        block(w, .12, h, c)
        block(w*.62, .02, h*.34, CREAM, 0, -.065, h*.48)
        block(w*.4, .02, h*.07, CREAM, 0, -.065, h*.2)


def row(w, h, d=.55):
    """한 칸에 꽂힌 책들. 가운데 기준, 앞면 -y"""
    x = -w/2+.06
    while x < w/2-.2:
        k = random.random()
        if k < .1 and x < w/2-.75:      # 눕혀 쌓은 책
            z = 0
            for i in range(random.choice((2, 3))):
                t = random.uniform(.11, .15); block(.62-.05*i, d-.06, t, random.choice(BOOKS), x+.33, 0, z); z += t
            x += .7
        elif k < .2 and x < w/2-.65:
            with at(x+.3, -.1, 0): cover(.48, h*.76, random.choice(BOOKS))
            x += .62
        elif k < .25: x += .2
        else:
            t, c = random.uniform(.13, .2), random.choice(BOOKS)
            q = h*random.uniform(.66, .88)
            block(t-.015, d-random.uniform(0, .1), q, c, x+t/2, 0, 0)
            x += t


def plant_hang(x, y, z):
    with at(x, y, z):
        lathe([(.12, 0), (.24, .06), (.28, .3), (.2, .3)], POT, 12)
        for i in range(6):
            a = i*2.4; r = .16+.03*(i % 3); l = .25+.17*(i % 4)
            tube([(r*.5*cos(a), r*.5*sin(a), .3), (.3*cos(a), .3*sin(a), .34), (.36*cos(a), .36*sin(a), .2-l)], [.07, .11, .04], LEAF, 5)


def plant(s=1):
    with at(size=s):
        lathe([(.26, 0), (.36, .06), (.44, .6), (.36, .6), (.01, .54)], POT, 16)
        for i in range(7):
            a, u = i*2.4, .5+.16*(i % 3)
            p = flow([(0, 0, .5), (u*.5*cos(a), u*.5*sin(a), 1.1+.1*(i % 4)), (u*1.25*cos(a), u*1.25*sin(a), 1.25+.22*(i % 4))], 3)
            tube(p, [.03, .05, .12, .19, .2, .13, .02][:len(p)], LEAF if i % 2 else GREEN2, 5)


def case(w, h=4.15, n=5, ladder=False, hang=False):
    """높은 책장. 앞면 -y, 깊이 .9"""
    box(w, .9, .26, DARKW, .05, .03, seg=1)
    for s in (-1, 1): box(.16, .9, h, WOOD, .05, .03, x=s*(w/2-.08), seg=1)
    block(w-.1, .1, h-.1, WOOD2, 0, .38)
    box(w+.14, 1.02, .2, WOOD, .06, .05, z=h-.06)
    step = (h-.36)/n
    for i in range(n):
        z = .26+step*i
        block(w-.2, .8, .09, WOOD, 0, 0, z-.02)
        with at(0, -.05, z+.07): row(w-.42, step-.12)
    if ladder:
        x = random.choice((-.5, .5))
        with at(x, -.98, 0, tilt=-8.5):
            for s in (-1, 1): box(.09, .12, h-.25, LIGHTW, .03, .02, x=s*.32, seg=1)
            for i in range(8): block(.62, .09, .07, LIGHTW, 0, 0, .35+.45*i)
    if hang: plant_hang(w/2-.5, -.12, h+.14)


def cushion(x, y, z, c=GREEN, r=.95):
    box(r, r*.85, .2, c, .2, .09, x=x, y=y, z=z, seg=4)


def rug(rx, c1, c2):
    disc(rx, .05, c1, e=.02, seg=44)
    disc(rx-.3, .06, c2, e=.01, seg=44)
    disc(rx-.42, .066, c1, e=.01, seg=44)


def pouf(c, x, y, r=.62):
    lathe([(r*.7, .05), (r, .2), (r*1.04, .38), (r*.8, .58), (.1, .62), (.01, .6)], c, 18, x, y)
    for i in range(9):
        a = 2*pi*i/9
        tube([(x+q*r*cos(a), y+q*r*sin(a), z) for q, z in ((1.0, .18), (1.05, .38), (.8, .59), (.15, .63))], .02, IVORY, 4)


def low_table(w, d, h=.7):
    for sx in (-1, 1):
        for sy in (-1, 1): box(.14, .14, h, DARKW, .05, .02, x=sx*(w/2-.3), y=sy*(d/2-.25))
    box(w, d, .16, WOOD, .3, .06, z=h-.12, seg=5)


def open_book(s=.7):
    with at(size=s):
        for k in (-1, 1):
            with at(k*.33, 0, .03, lean=-k*7): box(.66, .92, .07, PAPER, .03, .02, seg=1)
        block(1.36, .98, .03, random.choice(BOOKS))


def pile(n, s=1):
    z = 0
    for i in range(n):
        with at(0, 0, z, turn=random.uniform(-16, 16)): block((.72-.03*i)*s, .52*s, .145, BOOKS[(i*3+n) % 8])
        z += .15


# ---- 책장: 왼쪽 벽과 뒤쪽 벽 ----
for i, y in enumerate((-10.2, -5.9, -1.6, 2.7, 7.0)):
    with at(-W/2+.55, y, 0, turn=90): case(4.1, ladder=i in (2, 4), hang=i in (0, 3))
for i, x in enumerate((-15.2, -10.9, -6.6)):
    with at(x, D/2-.55): case(4.1, ladder=i == 1, hang=i == 2)
for i, x in enumerate((7.6, 11.9, 16.2)):
    with at(x, D/2-.55): case(4.1, ladder=i == 1, hang=i in (0, 2))

# ---- 계산대 (앞 왼쪽). 직원은 왼쪽 벽 쪽, 앞면은 책 진열 쪽 ----
with counter(-14.6, -7.9, 0, 6.0):
    box(COUNTER_D-.1, 5.8, 1.56, WOOD, .16, .05, seg=5)
    box(COUNTER_D, 5.9, .22, DARKW, .18, .05, seg=5)
    for i in range(4): box(.08, 1.16, .86, LIGHTW, .06, .03, x=COUNTER_D/2-.05, y=-2.04+1.36*i, z=.42)
    counter_top(CREAM, length=6.0)
    with at(-.1, .5, COUNTER_H): register('3F7F62')
    with at(.3, -.75, COUNTER_H): reader('D9AE7C')
    with at(.1, -2.1, COUNTER_H, turn=80): pile(4)
    with at(.15, 2.3, COUNTER_H): pile(2)

# ---- 앞 오른쪽 책 진열 ----
def slope(w, seed):
    """양쪽으로 비스듬한 허리 높이 책장. 앞뒤 모두 표지가 보인다"""
    box(w, 1.5, .24, DARKW, .06, .03)
    for s in (-1, 1):
        with at(s*(w/2-.09), 0, 0, turn=90): slab([(-.74, .2), (.74, .2), (.74, 1.0), (.36, 1.98), (-.36, 1.98), (-.74, 1.0)], .18, WOOD, .04)
    box(w-.2, .62, .12, WOOD, .04, .03, z=1.9)
    box(w-.2, .14, 1.7, WOOD2, .03, .02, z=.2)
    for s in (0, 180):
        with at(turn=s):
            box(w-.2, .66, .08, WOOD, .03, .02, y=-.37, z=.98)
            with at(0, -.4, .25): row(w-.5, .72, .5)
            n = int((w-.4)/.72)
            for i in range(n):
                with at(-(w-.5)/2+(w-.5)*(i+.5)/n, -.5, 1.07): cover(.54, .74, BOOKS[(i*3+seed+(s > 0)*2) % 8])
    for i, x in enumerate((-w*.28, w*.2)):
        with at(x, 0, 2.02): cover(.5, .66, BOOKS[(seed+4*i+1) % 8])


for i, x in enumerate((2.0, 7.7, 13.4)):
    with at(x, -5.2): slope(4.2, i*2)


def show_table(w, d, seed):
    """새 책을 펼쳐 놓는 낮은 탁자"""
    for sx in (-1, 1):
        for sy in (-1, 1): box(.2, .2, .9, DARKW, .06, .03, x=sx*(w/2-.22), y=sy*(d/2-.22))
    box(w-.3, d-.3, .1, WOOD2, .05, .03, z=.24)
    box(w, d, .18, WOOD, .14, .05, z=.86, seg=4)
    for i, x in enumerate((-w*.3, 0, w*.3)): box(.95, d-.7, .42, IVORY, .08, .04, x=x, z=.33)
    for i in range(3):
        with at(-w*.3+w*.3*i, .32, 1.04): cover(.74, .96, BOOKS[(seed+i*3) % 8])
    for i in range(4):
        with at(-w*.36+w*.24*i, -.55, 1.04, turn=random.uniform(-6, 6)): pile(1+(i+seed) % 3)


with at(2.0, -10.2): show_table(4.4, 2.3, 0)
with at(13.4, -10.2): show_table(4.4, 2.3, 3)
# 빙글빙글 쌓아 올린 책 탑
with at(7.7, -10.2):
    disc(1.75, .16, DARKW, seg=36); disc(1.62, .5, WOOD, z=.12, e=.05, seg=36); disc(1.7, .1, CREAM, z=.6, seg=36)
    for i in range(30):
        a = i*.62; r = 1.02-.62*(i/30)
        with at(r*cos(a), r*sin(a), .68+.076*i, turn=a*180/pi+90): block(.95-.012*i, .66-.008*i, .145, BOOKS[i % 8])
    disc(.4, 2.2, WOOD2, z=.68, seg=12)
    with at(0, 0, 2.95, turn=20): cover(.7, .92, BOOKS[0])
# 어린이 책: 낮은 책 수레와 동그란 방석
with at(17.9, -7.4, 0, turn=90):
    slab([(-1.7, .35), (1.7, .35), (1.9, 1.05), (-1.9, 1.05)], 1.3, GREEN2, .06)
    for sx in (-1, 1):
        for y in (-.72, .72):
            with at(sx*1.15, y, .34, tilt=90): disc(.34, .12, LIGHTW, z=-.06, seg=18); disc(.12, .16, GOLD, z=-.08, seg=10)
    for i in range(6):
        with at(-1.45+.58*i, .1, .98): cover(.5, .62, BOOKS[(i*3+1) % 8])
    for i in range(6):
        with at(-1.45+.58*i, -.36, .84): cover(.5, .56, BOOKS[(i*3+4) % 8])
for x, y, c in ((17.2, -11.0, BOOKS[2]), (18.5, -12.0, BOOKS[1]), (17.9, -4.1, BOOKS[4])): pouf(c, x, y, .55)

# ---- 안쪽: 커다란 책이 선 계단 자리 ----
with at(.6, 9.3):
    for i, (w, d, y) in enumerate(((9.6, 7.2, -.3), (8.0, 5.2, .6), (6.4, 3.3, 1.45))):
        z = .55*i
        box(w, d, .55, WOOD if i % 2 == 0 else WOOD2, .1, .05, y=y, z=z)
        box(w+.04, d+.04, .1, LIGHTW, .1, .04, y=y, z=z+.47)
    for x, y, z, c in ((-3.7, -3.35, .57, GREEN), (-.9, -3.35, .57, GREEN2), (2.7, -3.35, .57, GREEN), (4.25, -.6, .57, GREEN2), (-4.25, .4, .57, GREEN), (-2.5, -1.35, 1.12, GREEN2), (.8, -1.35, 1.12, GREEN), (3.35, 1.2, 1.12, GREEN)): cushion(x, y, z, c, .95 if abs(x) < 4 else .8)
    with at(-1.0, -1.35, 1.14, turn=12): pile(3)
    with at(1.0, -3.3, .57, turn=-15): open_book()
    with at(0, 1.5, 1.67, turn=16), hero():
        with at(tilt=-4):
            w, h, t = 3.5, 4.5, 1.05
            box(w-.2, t-.3, h-.26, PAPER, .06, .03, z=.13)
            for i in range(5): box(.03, t-.42-.12*(i % 2), h-.4, IVORY, .01, .005, x=w/2-.09, z=.2)
            for s in (-1, 1): box(w, .16, h, CREAM, .12, .05, y=s*(t/2-.08), seg=4)
            tube([(-w/2+.02, 0, .06), (-w/2+.02, 0, h-.06)], t/2, GREEN, 18)
            for z in (.7, h-.7): tube([(-w/2+.02, 0, z-.1), (-w/2+.02, 0, z+.1)], t/2+.04, GOLD, 18)
            for sx, sz in ((1, 0), (1, 1)):
                p = [(w/2+.03, -.03), (w/2+.03, .85), (w/2-.82, -.03)]
                slab([(a, b if sz == 0 else h-b) for a, b in p], .2, GREEN, .03, -t/2+.08)
            frame(w-1.0, h-1.0, .045, GOLD, .25, -t/2-.01, h/2, .12)
            star = [(.62*(1 if i % 2 == 0 else .55)*cos(pi/2+pi*i/5), .62*(1 if i % 2 == 0 else .55)*sin(pi/2+pi*i/5)) for i in range(10)]
            slab([(x+.12, z+h/2) for x, z in smooth(star, 2)], .14, GOLD, .05, -t/2-.02)
            tube([(.5, -.1, h-.1), (.5, -.35, h+.12), (.5, -t/2-.1, h-.2), (.52, -t/2-.09, h-1.0)], [.1, .1, .1, .12], BOOKS[0], 6)
for x in (-5.0, 6.0):
    with at(x+.1, 11.7): plant(1.35)

# ---- 안쪽 왼쪽: 초록 소파 둘과 동그란 깔개 ----
with at(-12.4, 6.6):
    rug(3.5, IVORY, GREEN2)
    with at(-.1, 2.55, .05): sofa(3.5, GREEN, DARKW)
    with at(-2.75, -.5, .05, turn=90): sofa(2.8, GREEN, DARKW)
    with at(.1, .1, .06):
        low_table(2.2, 1.3)
        with at(-.5, .1, .74, turn=12): open_book()
        with at(.6, .1, .74): pile(3, .85)
    pouf(CREAM, 2.3, .4); pouf(CREAM, .9, -2.0)
    for x, c in ((-.95, CREAM), (1.0, LIGHTW)):
        with at(x, 2.55, .82, turn=8*x, tilt=-18): box(.62, .22, .6, c, .16, .1, seg=4)
    with at(3.0, 2.9):       # 키 큰 등
        disc(.42, .1, GOLD, seg=20); disc(.05, 3.1, GOLD, z=.05, seg=8)
        lathe([(.32, 3.55), (.6, 2.8), (.56, 2.8), (.28, 3.52)], CREAM, 20); ball(.24, LAMP, 0, 0, 2.98, 10)

# ---- 안쪽 오른쪽: 긴 책상 ----
with at(12.2, 9.0):
    for s in (-1, 1): box(.26, 1.5, .98, DARKW, .08, .04, x=s*2.7)
    box(6.4, 1.9, .16, WOOD, .16, .06, z=.95, seg=4)
    for x in (-1.6, 1.6):
        with at(x, .3, 1.1):
            disc(.26, .07, GOLD, seg=16); disc(.045, .75, GOLD, z=.05, seg=8)
            lathe([(.2, 1.02), (.42, .6), (.39, .6), (.17, 1.0)], GREEN2, 18); ball(.15, LAMP, 0, 0, .68, 8)
    for x, y, a in ((-2.3, -.4, 6), (0, -.45, -8), (2.3, -.42, 4), (.1, .45, 176)):
        with at(x, y, 1.1, turn=a): open_book(.62)
    with at(-2.6, .5, 1.1): pile(3, .8)
    for i, x in enumerate((-2.1, 0, 2.1)):
        with at(x, -1.6, 0, turn=180): cafe.chair(CREAM, DARKW)
        with at(x, 1.6): cafe.chair(CREAM, DARKW)

# ---- 오른쪽 앞 아늑한 자리 ----
with at(14.6, 3.6):
    rug(2.75, CREAM, WOOD)
    with at(2.3, .1, .05, turn=-90): sofa(2.8, GREEN, DARKW)
    with at(-1.7, 1.2, .05, turn=60): sofa(1.55, CREAM, DARKW)
    with at(-1.5, -1.5, .05, turn=125): sofa(1.55, CREAM, DARKW)
    with at(.35, .05, .06):
        low_table(1.2, 1.9)
        with at(0, .4, .74, turn=80): open_book(.6)
        with at(0, -.5, .74): cafe.mug(CREAM, .9)
with at(17.9, 7.3): plant(1.2)
with at(17.9, -1.0): plant(1.1)
with at(-12.9, -12.3): plant(1.1)
with at(-12.2, -1.3): slope(4.2, 5)

# ---- 입구 위 간판: 펼친 책 모양 ----
sign([(-1.12, -.4), (-.55, -.46), (0, -.36), (.55, -.46), (1.12, -.4), (1.12, .4), (.55, .5), (0, .4), (-.55, .5), (-1.12, .4)], GREEN, CREAM, WOOD2)


def ground():
    w, d = W-.02, D-.02
    box(w, d, FLOOR_H, WOOD2, .1, .02)
    k = 1.52                                  # 바구니 무늬 마루
    nx, ny = int((w-.7)/k), int((d-.7)/k)
    kx, ky = (w-.7)/nx, (d-.7)/ny
    tone = {0: [], 1: [], 2: []}
    for i in range(nx):
        for j in range(ny):
            x, y = -(w-.7)/2+kx*(i+.5), -(d-.7)/2+ky*(j+.5)
            for q in range(3):
                o = (q-1)/3
                tone[(i*5+j*3+q) % 3].append((x, y+o*ky, kx-.04, ky/3-.04) if (i+j) % 2 else (x+o*kx, y, kx/3-.04, ky-.04))
    for t, c in enumerate((mat('D3A877'), mat('CDA06E'), mat('D8AF80'))): quads(tone[t], c, FLOOR_H+.012)
    # 밝은 돌길: 입구에서 곧장 들어와 오른쪽으로
    z = FLOOR_H+.022
    quads([(GX, -6.55, 4.5, 13.8), (9.035, -1.2, 20.57, 3.1)], IVORY, z)
    quads([(GX-1.45+1.45*i, -12.7+1.52*j, 1.38, 1.45) for i in range(3) for j in range(9)]+
          [(-.42+1.53*i, -1.96+1.5*j, 1.46, 1.43) for i in range(13) for j in range(2)], STONE, z+.01)


finish('bookstore', limit=75000, floor=ground)
