import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *
import shop_kit
shop_kit._lower_counter = lambda: None

IVORY, CREAM = mat('F6EEDD'), mat('DFCFB2')
GOLD = mat('D9B566', METAL)
STEEL, EDGE = mat('BECCD4', METAL), mat('82929F', METAL)
DARK, LIGHT = mat('383638'), mat('FFE7AE', LIT)

# 벽면과 맞닿는 뒷판, 문 주위의 금속 몰딩
box(5.52, .39, 5.13, IVORY, .14, .075, y=-.195)
box(4.18, .19, 4.42, GOLD, .085, .045, y=-.405)
box(3.96, .11, 4.31, DARK, .05, .024, y=-.455)
for s in (-1, 1):
    box(1.913, .08, 4.21, STEEL, .032, .018, x=.977*s, y=-.498, z=.045)
    box(.083, .063, 4.24, EDGE, .025, .015, x=1.929*s, y=-.523, z=.035)
    with at(2.435*s, -.395):
        box(.70, .34, 4.83, IVORY, .105, .052)
        frame(.51, 4.09, .023, GOLD, .105, y=-.17, z=2.335)
        box(.719, .43, .245, CREAM, .085, .04)
        box(.73, .445, .067, GOLD, .07, .024, z=.22)
for x in (-.855, .855):
    box(1.19, .05, .068, GOLD, .023, .017, x=x, y=-.609, z=4.806)
box(4.2, .29, .075, EDGE, .06, .025, y=-.52)
box(5.6, .61, .69, IVORY, .12, .063, y=-.305, z=4.51)
box(5.56, .615, .071, GOLD, .07, .025, y=-.317, z=4.49)

# 둥근 표시등과 호출 단추
def lamp(x, z, y, radius, color):
    with at(x, y, z, tilt=90):
        disc(radius, .054, GOLD, e=.018, seg=24)
        disc(radius*.78, .044, color, z=.038, e=.02, seg=24)


lamp(0, 4.84, -.604, .292, LIGHT)
box(.39, .063, .9, GOLD, .03, .024, x=2.435, y=-.587, z=1.58)
box(.32, .052, .824, DARK, .025, .019, x=2.435, y=-.601, z=1.618)
lamp(2.435, 2.22, -.615, .135, LIGHT)
lamp(2.435, 1.84, -.615, .135, STEEL)

finish('dept_lift')
