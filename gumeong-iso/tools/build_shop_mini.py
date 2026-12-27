"""미니커피 (보통): 장난감 같은 노란 간이 카페. 어마어마하게 큰 종이컵이 주문대에 붙어 있다."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_cafe import *
import shop_kit

YEL, LEMON, IVORY = mat('FFC93C'), mat('FFE48A'), mat('FFF7E2')
WOOD, BROWN = mat('D8A262'), mat('8A5A34')

L = 3.3
with counter(-2.1, -1.45, 0, L):
    box(COUNTER_D, L, 1.56, YEL, .42, seg=6)
    for k in range(-4, 5): box(.07, .2, 1.2, IVORY, .03, .02, x=COUNTER_D/2, y=k*.27, z=.14, seg=1) if k % 2 else None
    counter_top(IVORY, r=.46, ret=False, length=L)
    with at(-.1, -.85, COUNTER_H): register('F0A92B')
    with at(.3, .15, COUNTER_H): reader('FFC93C')
    with at(-.05, 1.05, COUNTER_H, turn=-90): machine(YEL)
# 거대한 종이컵
with at(-1.75, 2.15, 0):
    disc(1.25, .16, LEMON, e=.06, seg=32)
    with at(z=.14): paper_cup(3.5, IVORY, YEL, IVORY, BROWN)
    with at(.86, -.72, 1.55, turn=52):        # 컵 띠의 동그란 원두 무늬
        with at(tilt=94): disc(.42, .09, IVORY, seg=22)
        with at(0, -.1, 0, lean=24):
            for s in (-1, 1): ball(.17, BROWN, s*.1, 0, 0, 12, 1.45)
with at(.55, 3.55): case(1.6, YEL, IVORY, ((LEMON, IVORY), (mat('F6B2B5'), IVORY), (COFFEE, LEMON)))

# 햇빛 가리개 달린 긴 탁자
with at(2.95, 2.9, 0):
    box(1.9, 1.05, .14, YEL, .1, .05, z=.92)
    for s in (-1, 1):
        tube([(s*.6, -.7, .07), (s*.6, .1, .95)], .07, WOOD, 6)
        tube([(s*.6, .7, .07), (s*.6, -.1, .95)], .07, WOOD, 6)
        box(1.9, .42, .13, YEL, .08, .05, y=s*.95, z=.48)
        tube([(s*.6, -.95, .5), (s*.6, .95, .5)], .05, WOOD, 6)
    tube([(0, 0, .9), (0, 0, 3.3)], .06, IVORY, 8)
    n, m = 16, shop_kit._stack[-1]
    rows = [[shop_kit.bm.verts.new(m @ Vector((r*cos(2*pi*i/n), r*sin(2*pi*i/n), z))) for i in range(n)] for r, z in ((.05, 3.32), (.75, 3.06), (1.35, 2.6), (1.33, 2.5), (.72, 2.95), (.05, 3.2))]
    made = []
    for p, q in zip(rows, rows[1:]):
        for i in range(n):
            made.append(shop_kit.bm.faces.new((p[i], p[(i+1) % n], q[(i+1) % n], q[i])))
            made[-1].material_index, made[-1].smooth = (YEL, IVORY)[i//2 % 2], True
    bmesh.ops.recalc_face_normals(shop_kit.bm, faces=made)
    ball(.12, YEL, 0, 0, 3.34, 10)
    with at(-.55, -.1, 1.06): paper_cup(.45, IVORY, YEL, IVORY)
    with at(.55, .1, 1.06): cake(LEMON, IVORY)
# 동그란 탁자 둘
for x, y, t in ((2.6, -1.0, 25), (.65, -3.35, 8)):
    with at(x, y, 0, turn=t):
        h = round_table(.72, IVORY, YEL)
        with at(-.25, .1, h): mug(YEL)
        with at(.28, -.12, h): paper_cup(.45, IVORY, YEL, IVORY)
        for s in (0, 180):
            with at(turn=s+90):
                with at(0, 1.12): chair(YEL, WOOD)
sign([(x*1.0, z) for x, z in rr(2.0, 1.1, .4, 5)], YEL, IVORY, YEL, spot=(-3.7, -3.7, 0))
finish('mini')
