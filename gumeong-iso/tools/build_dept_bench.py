import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *
import shop_kit
shop_kit._lower_counter = lambda: None

IRON = mat('494541', METAL)
WOOD, HONEY = mat('B47B51'), mat('C59062')
BRASS = mat('BE995E', METAL)

# 네 장의 좌판과 뒤로 누운 등판
for i in range(4):
    box(4.38, .291, .135, (HONEY, WOOD)[i % 2], .055, .032,
        y=-.61+.324*i, z=.715)
with at(0, .525, .875, tilt=-12):
    for i in range(3):
        box(4.38, .13, .317, WOOD, .05, .033, z=.36*i)

# 주철 옆틀은 한 평면에서 휘어지는 막대로 만든다.
def rail(points, radius=.08, steps=3):
    tube(flow([(0, y, z) for y, z in points], steps), radius, IRON, 8)


for side in (-1, 1):
    with at((2.3-.1)*side):
        for s in (-1, 1):
            box(.2, .255, .06, IRON, .04, .02, y=.64*s, seg=2)
            rail([(.64*s, .035), (.55*s, .35), (.535*s, .697)], .091)
        rail([(-.59, .16), (-.36, .383), (0, .44), (.36, .383), (.59, .16)])
        rail([(-.66, .65), (-.752, .712), (-.68, .777), (-.45, .775), (.32, .775),
              (.538, .91), (.733, 1.86), (.719, 1.96), (.644, 1.98), (.608, 1.912)], .094)
        rail([(.606, 1.286), (.402, 1.194), (-.395, 1.27), (-.568, 1.18),
              (-.566, .977), (-.418, .905), (-.31, .994), (-.357, 1.079)], .079, 4)
        for y, z, radius in ((.608, 1.912, .094), (-.357, 1.079, .074), (-.66, .65, .094)):
            ball(radius, IRON, y=y, z=z, seg=10)
        for y, z in ((-.698, .712), (.674, 1.928)):
            with at(.078*side, y, z, lean=90*side):
                disc(.052, .022, BRASS, e=.01, seg=10)

# 양 끝 장식까지 포함해 바닥 중심을 원점에 맞춘다.
center_y = (min(v.co.y for v in bm.verts) + max(v.co.y for v in bm.verts)) / 2
for v in bm.verts:
    v.co.y -= center_y

finish('dept_bench')
