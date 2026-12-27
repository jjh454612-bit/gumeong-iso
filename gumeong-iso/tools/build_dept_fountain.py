import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *
import shop_kit
shop_kit._lower_counter = lambda: None

IVORY, SAND = mat('F6EEDD'), mat('DFCEB2')
GOLD = mat('D9B566', METAL)
POOL, JET, FOAM = (mat(c, GLOSS) for c in ('7DC4DF', 'ADE4F1', 'DCF8FF'))


def ring(profile, color, n=48):
    skin([[(r*cos(2*pi*i/n), r*sin(2*pi*i/n), z) for i in range(n)]
          for r, z in profile], color, closed=True)


# 낮은 원형 단과 물을 둘러싼 대리석 난간
disc(3.78, .205, IVORY, seg=48)
ring([(3.72, .13), (3.79, .14), (3.79, .202), (3.76, .226), (3.72, .215)], GOLD)
ring([(2.59, .19), (3.02, .19), (3.04, .23), (3.04, .31), (2.98, .34),
      (2.98, .83), (2.59, .83)], SAND)
ring([(2.55, .756), (3, .756), (3.048, .8), (3.048, .912),
      (3, .954), (2.59, .954), (2.55, .91)], IVORY)
disc(2.62, .12, POOL, z=.673, seg=48)
border = rr(1.42, .281, .1, 2)
for index, z in ((9, -.1405), (3, .1405)):
    border.insert(index, (0, z))
for i in range(8):
    with at(turn=45*i):
        box(.58, .57, .21, IVORY, .069, .033, y=-2.817, z=.777, seg=1)
        box(.51, .26, .63, IVORY, .046, .022, y=-2.938, z=.21, seg=1)
        box(.593, .32, .15, SAND, .049, .026, y=-2.963, z=.201, seg=1)
    with at(turn=45*i+22.5):
        tube([(2.994*sin(x/2.98), -2.994*cos(x/2.98), .545+z)
              for x, z in border], .033, GOLD, 5, True)

# 두 단의 굽 달린 그릇
def bowl(base, top, radius, segments):
    with at(z=base):
        h, r = top-base, radius
        lathe([(.51*r, -.05), (.51*r, .065), (.47*r, .11), (.391*r, .13),
               (.286*r, .18), (.192*r, .39*h), (.213*r, .54*h),
               (.355*r, .6*h), (.68*r, .696*h), (.91*r, h-.18),
               (r, h-.115), (r, h-.035), (.965*r, h), (.83*r, h)], IVORY, segments)
        disc(.854*r, .064, POOL, z=h-.042, seg=segments)


bowl(.79, 1.945, 1.53, 28)
bowl(1.96, 2.858, .89, 20)
lathe([(.198, 2.87), (.186, 2.933), (.105, 3.01), (.105, 3.082)], SAND, 14)

# 넘치는 물줄기는 물받이 가장자리에서 넓고 아래로 갈수록 가늘다.
for count, radius, top, bottom, width in ((8, 1.53, 1.945, .793, .149),
                                          (4, .89, 2.858, 1.967, .099)):
    for i in range(count):
        with at(turn=360*i/count):
            tube([(0, -radius-d, z) for d, z in
                  ((-.31, top-.072), (-.1, top+.002), (.034, top-.014),
                   (.116, top-.116), (.16, top-.28), (.21, bottom-.02))],
                 [width*k for k in (.63, 1.08, 1, .87, .68, .48)], JET, 6)
            ball(width*1.29, FOAM, y=-radius-.21, z=bottom, flat=.29, seg=8)

for i in range(8):
    with at(turn=i*45+22.5):
        lathe([(.129, .77), (.129, .84), (.081, .88), (.068, .988), (.05, 1.01)],
              GOLD, 8, y=-2.245)
        tube([(0, -2.245+.51*t, .984+.987*t-1.22*t*t)
              for t in (0, .2, .4, .6, .8, 1)], .037, JET, 5)
        ball(.104, FOAM, y=-1.755, z=.793, flat=.36, seg=6)
for i in range(4):
    with at(turn=i*90+45):
        tube([(0, 0, 3.038), (0, -.073, 3.3), (0, -.211, 3.47), (0, -.31, 3.48),
              (0, -.426, 3.36), (0, -.488, 3.165), (0, -.525, 2.86)],
         [.077, .083, .071, .058, .052, .045, .041], JET, 7)

finish('dept_fountain')
