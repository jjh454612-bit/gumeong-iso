"""광역시 (최고급): 밤의 큰 도시. 빌딩들이 진열대가 되고, 무대에는 긴 외투 한 벌."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_wear import *
import shop_kit

COAL, SLATE, GOLD = mat('3A3B41'), mat('55575F'), mat('D6A94F', METAL)
CAMEL, IVORY, NIGHT = mat('C6965A'), mat('F1E7D3'), mat('2A2B31')
GLOW = mat('FFE09A', LIT)


def pane(w, h, x, y, z, color):
    """벽에 붙은 납작한 창 하나"""
    m = shop_kit._stack[-1]
    f = shop_kit.bm.faces.new([shop_kit.bm.verts.new(m @ Vector(p)) for p in ((x-w/2, y, z), (x+w/2, y, z), (x+w/2, y, z+h), (x-w/2, y, z+h))])
    f.material_index = color


def tower(w, d, h, nx, nz, step=True, color=COAL):
    """불 켜진 빌딩. 윗면 높이를 돌려준다"""
    box(w+.16, d+.16, .16, GOLD, .05, .03)
    box(w, d, h, color, .05, .03, z=.1, seg=2)
    for turn, a, b in ((0, w, d), (90, d, w), (180, w, d), (-90, d, w)):
        n = max(1, round(nx*a/w))
        with at(turn=turn):
            for i in range(n):
                for j in range(nz):
                    lit = (i*5+j*3+turn//90) % 4 != 0
                    pane(a/n*.52, h/nz*.58, -a/2+a/n*(i+.5), -b/2-.012, .1+h/nz*(j+.24), GLOW if lit else SLATE)
    box(w+.08, d+.08, .1, GOLD, .05, .03, z=h+.08)
    return h+.18


L = 3.2
with counter(-2.2, 1.0, 0, L):
    box(COUNTER_D, L, 1.56, COAL, .16)
    box(1.4, .9, 1.54, COAL, .12, x=-1.25, y=L/2-.53)
    for z in (0, 1.42): box(COUNTER_D+.05, L+.05, .13, GOLD, .18, z=z)
    with at(COUNTER_D/2, 0, 0, turn=90):       # 앞면의 빌딩 숲
        for i, h in enumerate((.6, .95, .5, 1.1, .75, .9, .55)):
            x = -1.26+i*.42
            box(.36, .1, h, SLATE, .03, .015, x=x, z=.16, seg=1)
            for j in range(int(h/.24)):
                for k in (-.08, .08): pane(.09, .12, x+k, -.062, .25+.23*j, GLOW)
    counter_top(NIGHT, r=.18, length=L)
    with at(-.12, -.85, COUNTER_H): register('2A2B31')
    with at(.3, .95, COUNTER_H): reader('D6A94F')

# 무대: 긴 외투 한 벌
with at(1.45, 1.5):
    t = stage(1.95, COAL, GOLD, SLATE)
    with at(z=t, turn=35, size=1.32), hero():
        mannequin(.42, GOLD, lambda: jacket(CAMEL, NIGHT, h=1.62, flare=1.22, open_=IVORY, buttons=GOLD, belt=NIGHT), neck=1.62, r=.46)
# 무대 뒤 스카이라인
with at(3.72, 3.5):
    t = tower(1.15, 1.05, 2.5, 3, 7)
    with at(z=t):
        t2 = tower(.75, .7, .8, 2, 2)
        with at(z=t2): lathe([(.16, 0), (.12, .2), (.03, .3), (.02, .85), (.002, .9)], GOLD, 10)
# 앞쪽: 낮은 빌딩 위에 개어 놓은 옷
with at(3.55, -2.35):
    t = tower(1.3, 1.3, 1.5, 3, 4)
    with at(z=t, turn=35): folded([CAMEL, NIGHT, IVORY], 1.05, GOLD)
with at(2.2, -3.55):
    t = tower(1.25, 1.2, .72, 3, 2, color=SLATE)
    with at(z=t, turn=35): folded([NIGHT, CAMEL], 1.05, GOLD)
with at(3.65, -3.75):
    t = tower(1.1, 1.0, .42, 3, 1)
    with at(z=t, turn=35): folded([IVORY], .9, CAMEL)
# 손님 자리
with at(-3.55, -2.95, 0, turn=90): sofa(2.6, SLATE, GOLD, CAMEL)
with at(-1.75, -2.95, 0):
    t = tea_table(.62, .72, NIGHT, GOLD)
    with at(0, 0, t): 
        for i, h in enumerate((.3, .45, .22)): box(.17, .17, h, GOLD, .02, .01, x=-.22+.22*i, y=.04*(-1)**i, seg=1)

SKY = [(4.5, 4.7), (3.9, 4.7), (3.9, 5.15), (2.9, 5.15), (2.9, 4.5), (1.9, 4.5), (1.9, 5.0), (1.0, 5.0), (1.0, 4.55), (.2, 4.55), (.2, 5.1), (-.7, 5.1),
       (-.7, 4.75), (-1.5, 4.75), (-1.5, 5.45), (-3.2, 5.45), (-3.2, 4.8), (-4.5, 4.8)]
PLATE = rr(2.04, 1.12, .16, 3)
finish('gwang', floor=lambda: floor(NIGHT, [COAL, mat('43454C')], 5, GOLD), wall=lambda: (back_wall(COAL, GOLD, NIGHT, SKY), wall_sign(PLATE, GOLD, IVORY)))
