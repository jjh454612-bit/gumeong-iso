"""매장과 매장 사이 유리벽의 틀 (길이 12.1(매장 깊이 4칸), 높이 4.6). 유리는 게임에서 끼운다."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *

GOLD, STONE = mat('D9B566', METAL), mat('EFE3D0')
W, H = 9.0+21.6/7, 4.6
with lowered(): pass      # 계산대 낮추기가 걸리지 않게
box(W, .13, .2, STONE, .05, .03)
box(W, .11, .07, GOLD, .03, .02, z=.19)
box(W, .09, .08, GOLD, .03, .02, z=H-.08)
for x in (-W/2+.06, W/2-.06):
    box(.12, .13, H+.06, GOLD, .04, .025, x=x)
    ball(.1, GOLD, x, 0, H+.1, 12)
for x in (-W/6, W/6): box(.05, .06, H-.2, GOLD, .02, .01, x=x, z=.15)
import shop_kit
shop_kit._half = (6.2, 4.55)
finish('dept_glass')
