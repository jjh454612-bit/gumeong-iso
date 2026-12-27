"""유니크 (보통): 조각보처럼 이어 붙인 파스텔 옷. 가운데 넓은 조각보 탁자를 둘러보는 장터형."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_wear import *

CREAM, WOOD = mat('F6ECD8'), mat('C99A6B')
P = [mat(c) for c in ('EFB3A6', 'A9C8DF', 'BFD2A0', 'F3D98F', 'C9B4DC')]
STITCH = mat('FFFFFF')


def patches(w, h, nx, nz, y, z0=0, seed=0):
    """앞면에 붙인 조각들"""
    for i in range(nx):
        for j in range(nz):
            box(w/nx-.03, .05, h/nz-.03, P[(i*2+j*3+seed) % 5], .04, .02, x=-w/2+w/nx*(i+.5), y=y, z=z0+h/nz*j+.015, seg=1)


def patch_coat(k, **q):
    def make():
        jacket(P[k % 5], P[(k+1) % 5], buttons=CREAM, **q)
        for i, (x, z) in enumerate(((-.2, .5), (.2, .62), (-.16, .2), (.22, .16))):
            box(.24, .05, .22, P[(k+2+i) % 5], .03, .015, x=x, y=-.215, z=z, seg=1)
    return make


L = 3.7
with counter(-1.45, 1.9, -90, L):
    box(COUNTER_D, L, 1.56, CREAM, .16)
    box(COUNTER_D+.05, L+.05, .14, WOOD, .18)
    with at(COUNTER_D/2, 0, 0, turn=90): patches(L-.5, 1.2, 6, 2, -.0, .24)
    with at(0, -L/2, 0): patches(COUNTER_D-.4, 1.2, 2, 2, 0, .24, 2)
    with at(0, L/2, 0, turn=180): patches(COUNTER_D-.4, 1.2, 2, 2, 0, .24, 1)
    counter_top(CREAM, r=.2, ret=False, length=L)
    with at(-.1, -.95, COUNTER_H): register('E8A596')
    with at(.25, .1, COUNTER_H): reader('C99A6B')
    with at(0, 1.15, COUNTER_H, turn=90): folded([P[1], P[0], P[3]], .95, CREAM)

# 가운데: 바닥까지 늘어진 조각보를 덮은 큰 탁자
with at(.35, -1.75):
    W, D, H = 3.7, 2.3, .95
    box(W, D, H-.02, CREAM, .14)
    for turn, w, off in ((0, W, D/2), (180, W, D/2), (90, D, W/2), (-90, D, W/2)):
        with at(turn=turn): patches(w-.2, H-.16, 5 if w == W else 3, 2, -off, .08, turn//90+1)
    for i in range(6):
        for j in range(4):
            box((W-.1)/6-.03, (D-.1)/4-.03, .05, P[(i*3+j*2) % 5], .05, .02, x=-(W-.1)/2+(W-.1)/6*(i+.5), y=-(D-.1)/2+(D-.1)/4*(j+.5), z=H-.03, seg=1)
    for x, y, t, cs in ((-1.25, -.55, 0, (0, 1, 2)), (-.3, -.6, 0, (3, 0)), (.65, -.55, 0, (4, 1, 3)), (-1.25, .55, 180, (2, 3)), (1.35, .5, 90, (1, 2, 0))):
        with at(x, y, H+.02, turn=t): folded([P[c] for c in cs], .98, CREAM)
    with at(.15, .5, H+.02, turn=20): mannequin(.55, WOOD, patch_coat(1), r=.36)

# 오른쪽 뒤: 옷걸이
with at(2.75, 3.6): rail(3.1, 2.55, WOOD, [patch_coat(i) for i in range(5)])
# 왼쪽: 옷 입힌 받침과 거울
with at(-3.6, -1.75, turn=55): mannequin(.8, WOOD, patch_coat(3, flare=1.1))
with at(-3.45, -3.6, turn=48):
    standing_mirror(WOOD)

POST = (-3.55, .75, 0)
sign(rr(2.0, 1.25, .2, 3), WOOD, CREAM, WOOD, CREAM, spot=POST)
with piece(2), at(*POST, turn=45):
    pts = rr(2.0, 1.25, .2, 1)
    for i in range(20):      # 둘레에 단 색색 방울
        t = i/20*6.5
        x, z = (-1+t, .62) if t < 2 else (1, .62-(t-2)) if t < 3.25 else (1-(t-3.25), -.63) if t < 5.25 else (-1, -.63+t-5.25)
        ball(.115, P[i % 5], x, -.02, 1.65+.625+z, 8)
finish('uniq')
