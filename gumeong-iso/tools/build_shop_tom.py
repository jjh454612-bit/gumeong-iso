"""톰브라우니 (고급): 초콜릿 케이크로 만든 옷 가게. 케이크 탁자가 줄지어 선 골목형."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_wear import *

CHOCO, CAKE, CREAM = mat('4A2A20'), mat('8A5638'), mat('F7ECDA')
MILK, GRAY = mat('B98560'), mat('8E8078')
C = ((CHOCO, CREAM), (CREAM, CHOCO), (CAKE, CREAM), (GRAY, CREAM))
wear = lambda i, **q: (lambda: jacket(*C[i % 4], buttons=MILK, open_=CREAM if C[i % 4][0] != CREAM else CAKE, **q))


def cake(w, d, layers, r=.14, drip=True):
    """케이크 한 덩이: 빵, 크림, 빵, 초콜릿 덮개. 윗면 높이를 돌려준다"""
    z = 0
    for i in range(layers):
        box(w, d, .3, CAKE, r, .05, z=z)
        z += .28
        box(w+.05, d+.05, .13, CREAM, r+.02, .055, z=z)
        z += .11
    box(w+.02, d+.02, .3, CHOCO, r, .06, z=z)
    if drip:       # 흘러내린 초콜릿
        n = round(w/.42)
        for s in (-1, 1):
            for i in range(n):
                x = -w/2+w/n*(i+.5)
                k = (.2, .34, .14, .28)[(i*3+(s > 0)) % 4]
                tube([(x, s*(d/2+.02), z+.1), (x, s*(d/2+.02), z-k)], .1, CHOCO, 7)
                ball(.1, CHOCO, x, s*(d/2+.02), z-k, 8)
        m = max(2, round(d/.42))
        for s in (-1, 1):
            for i in range(m):
                y = -d/2+d/m*(i+.5)
                k = (.3, .16, .24)[(i+(s > 0)) % 3]
                tube([(s*(w/2+.02), y, z+.1), (s*(w/2+.02), y, z-k)], .1, CHOCO, 7)
                ball(.1, CHOCO, s*(w/2+.02), y, z-k, 8)
    return z+.3


L = 3.3
with counter(-2.2, .1, 0, L):
    with at(turn=90): cake(L, COUNTER_D, 3)
    box(1.3, .85, 1.54, CAKE, .12, x=-1.25, y=L/2-.53)
    counter_top(CHOCO, r=.18, length=L)
    with at(-.12, -.9, COUNTER_H): register('8A5638')
    with at(.3, 1.0, COUNTER_H): reader('6B4028')

# 뒤쪽 줄: 긴 옷걸이
with at(1.35, 3.6): rail(5.2, 2.75, CHOCO, [wear(i) for i in range(7)])
# 앞쪽 줄: 긴 케이크 탁자 위에 개어 놓은 옷
with at(2.2, -3.55):
    t = cake(4.0, 1.5, 1)
    for i, (x, cs) in enumerate(((-1.4, (0, 2)), (-.45, (1, 0, 1)), (.5, (3, 1)), (1.45, (2, 0, 2)))):
        with at(x, 0, t, turn=0 if i % 2 else 180): folded([C[c][0] for c in cs], .98, MILK)
# 골목 안쪽: 옷 입힌 받침 둘 (조각 케이크 위)
for x, y, k in ((-3.35, -3.4, 0), (-1.35, -3.5, 1)):
    with at(x, y):
        disc(.72, .3, CAKE, e=.05, seg=26)
        disc(.75, .12, CREAM, z=.27, e=.05, seg=26)
        disc(.73, .2, CHOCO, z=.36, e=.05, seg=26)
        with at(z=.52, turn=20): mannequin(.55, MILK, wear(k*3, h=1.05), r=.34)

out = []      # 물결 테 과자 모양 간판
for (x0, z0), (x1, z1), n in (((1.02, -.62), (1.02, .62), 4), ((1.02, .62), (-1.02, .62), 7), ((-1.02, .62), (-1.02, -.62), 4), ((-1.02, -.62), (1.02, -.62), 7)):
    for i in range(n*4):
        t = i/(n*4)
        b = .07*abs(sin(pi*t*n))
        nx, nz = (z1-z0), -(x1-x0)
        q = sqrt(nx*nx+nz*nz)
        out.append((x0+(x1-x0)*t+b*nx/q, z0+(z1-z0)*t+b*nz/q))
sign(out, CHOCO, CREAM, CHOCO, plate_inset=.17)
finish('tom', floor=lambda: floor(CHOCO, [CREAM, CAKE], 7))
