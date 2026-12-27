"""발레이시아 (최고급): 발레 연습실과 오르골. 오르골 무대 위에 치마 한 벌, 벽에는 긴 거울과 연습 봉."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_wear import *

ROSE, PALE, CREAM = mat('F1BFBF'), mat('F9DFDC'), mat('FBF1E6')
GOLD, DEEP = mat('DDB26A', METAL), mat('DE9A9E')
C = ((ROSE, PALE), (CREAM, CREAM), (DEEP, ROSE), (PALE, CREAM))
tutu = lambda i: (lambda: dress(*C[i % 4], GOLD))


def bow(s, color):
    for k in (-1, 1):
        loop = flow([(0, 0, 0), (k*s*.2, -.03, s*.17), (k*s*.42, -.05, s*.24), (k*s*.53, -.04, s*.08), (k*s*.42, -.01, -s*.09), (k*s*.2, 0, -s*.05), (0, 0, 0)], 2)
        tube(loop, [s*(.05+.035*sin(pi*i/(len(loop)-1))) for i in range(len(loop))], color, 7)
        tube([(0, 0, 0), (k*s*.14, -.02, -s*.2), (k*s*.24, 0, -s*.42)], [s*.05, s*.065, s*.05], color, 8)
    ball(s*.11, color, 0, -.03, 0, 10)


L = 3.2
with counter(-2.3, -1.6, 0, L):
    staff(-1.36, .1)
    box(COUNTER_D-.06, L-.06, 1.56, ROSE, .5, seg=7)
    for z in (0, 1.42): box(COUNTER_D+.05, L+.05, .13, GOLD, .53, z=z, seg=7)
    with at(COUNTER_D/2, 0, 0, turn=90):
        for i in range(-3, 4): tube([(i*.34, -.0, .2), (i*.34, -.0, 1.4)], .05, PALE, 6)
        for s in (-1, 1): tube([(s*1.1*i/8, -.07, 1.3-.24*sin(pi*i/8)) for i in range(9)], .055, CREAM, 7)
        with at(0, -.12, 1.25): bow(.7, GOLD)
    counter_top(CREAM, r=.54, ret=False, length=L)
    with at(-.1, -.85, COUNTER_H): register('E3A6A8')
    with at(.25, .85, COUNTER_H): reader('DDB26A')

# 오르골 무대
with at(1.35, -.7):
    disc(1.85, .1, mat('FFE7AE', LIT), e=.02, seg=36)
    disc(1.95, .72, PALE, z=.06, e=.08, seg=36)
    for z in (.1, .7): disc(1.99, .1, GOLD, z=z, e=.03, seg=36)
    for i in range(16):
        a = 2*pi*i/16
        tube([(1.95*cos(a), 1.95*sin(a), .2), (1.95*cos(a), 1.95*sin(a), .68)], .06, ROSE, 6)
    disc(1.8, .06, CREAM, z=.77, e=.02, seg=36)
    disc(1.15, .16, ROSE, z=.82, e=.04, seg=32)
    disc(1.19, .06, GOLD, z=.88, e=.02, seg=32)
    with at(1.98, -.35, .45):       # 태엽 손잡이
        tube([(0, 0, 0), (.32, 0, 0)], .06, GOLD, 8)
        for s in (-1, 1): tube([(.36, s*.17+.14*cos(2*pi*i/12), .14*sin(2*pi*i/12)) for i in range(12)], .045, GOLD, 6, True)
    with at(z=.96, turn=35, size=1.62), hero(): mannequin(.55, GOLD, lambda: dress(ROSE, PALE, GOLD, wide=.78, layers=4), neck=1.35, r=.36)

# 벽 앞: 옷걸이와 긴 거울, 연습 봉
with at(2.8, 3.3): rail(2.9, 2.5, GOLD, [tutu(i) for i in range(3)], long_=1.35)
with at(-.75, 4.08):
    slab(rr(1.9, 2.5, .3, 4) and [(x, z+1.6) for x, z in rr(1.9, 2.5, .3, 4)], .12, GOLD, .04)
    slab([(x, z+1.6) for x, z in rr(1.68, 2.28, .24, 4)], .14, mat('CFE3EC', GLOSS), .01)
    for x, k in ((-.2, .55), (.12, .32)): tube([(x-k*.4, -.08, 1.75-k), (x+k*.4, -.08, 1.75+k)], .025, mat('FFFFFF'), 5)
for s in (-1, 1): tube([(-.75+s*.95, 3.95, 1.25), (-.75+s*.95, 3.55, 1.25)], .045, GOLD, 8)
tube([(-1.85, 3.55, 1.25), (.35, 3.55, 1.25)], .07, GOLD, 10)
for x in (-1.85, .35): ball(.1, GOLD, x, 3.55, 1.25, 10)
# 토슈즈를 올린 작은 받침
with at(3.6, -3.45):
    disc(.45, .1, GOLD, e=.03)
    disc(.08, .75, GOLD, z=.05, seg=10)
    disc(.82, .14, CREAM, z=.78, e=.05, seg=26)
    disc(.85, .06, GOLD, z=.8, e=.02, seg=26)
    for s in (-1, 1):
        with at(s*.24, 0, .92, turn=35+s*8):
            loft([(0, .24, .74, .11), (.05, .28, .8, .13), (.15, .26, .74, .12), (.22, .17, .5, .08)], ROSE if s > 0 else PALE, 3)
            with at(0, -.12, .22): bow(.3, GOLD)
# 손님 자리: 리본 달린 긴 의자
with at(-3.55, 1.75, 0, turn=90):
    sofa(2.4, ROSE, GOLD, CREAM)
    with at(0, .24, 1.2): bow(.8, GOLD)

arch = [(4.5, 4.5)]+[(2.6+1.35*cos(pi*i/10), 4.5+.42*sin(pi*i/10)) for i in range(1, 10)]+[(-2.0+1.9*cos(pi*i/12), 4.5+.8*sin(pi*i/12)) for i in range(1, 12)]+[(-4.5, 4.5)]
def wall():
    back_wall(ROSE, GOLD, PALE, arch, lamps=(1.85, 3.2))
    wall_sign([(1.02*cos(2*pi*i/28), .55*sin(2*pi*i/28)) for i in range(28)], GOLD, CREAM, z=3.72, size=1.55)
    with at(-2.35, 4.02, 4.72): bow(1.1, GOLD)


finish('balle', floor=lambda: floor(ROSE, [CREAM, PALE], 6, GOLD), wall=wall)
