"""뭉글레앙 (최고급): 뭉게구름과 패딩. 구름 무대가 앞쪽 가운데에 떠 있고 계산대는 뒤에서 내려다본다."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_wear import *

ICE, SKY, WHITE = mat('CFE2EF'), mat('9FC4DE'), mat('FAFCFD')
SILVER, PEARL = mat('CBD3DA', METAL), mat('E3E9EE')
C = (WHITE, ICE, SKY, PEARL)
puffer = lambda i, **q: (lambda: jacket(C[i % 4], SKY if i % 4 != 2 else WHITE, puffy=True, **q))


def cloud(r, n, k, z=0, h=1, seed=0):
    """둘레를 따라 뭉게뭉게"""
    for i in range(n):
        a = 2*pi*i/n
        q = k*(1+.22*sin(i*2.4+seed))
        ball(q, WHITE, r*cos(a), r*sin(a), z+q*.82*h, 12, .82*h)


L = 3.2
with counter(-2.0, 2.05, -90, L):
    box(COUNTER_D, L, 1.56, ICE, .4, seg=6)
    box(COUNTER_D+.05, L+.05, .1, SILVER, .43, z=1.44, seg=6)
    counter_top(WHITE, r=.46, ret=False, length=L)
    with at(-.1, -.85, COUNTER_H): register('8FB4CE')
    with at(.25, .85, COUNTER_H): reader('CBD3DA')
for i in range(8):      # 계산대 밑을 감싼 구름
    q = .3+.08*sin(i*2.1)
    ball(q, WHITE, -3.45+i*.41, 1.32-.05*(i % 2), q*.8, 12, .85)

# 구름 무대: 가장 큰 패딩 한 벌
with at(1.25, -.55):
    disc(1.7, .5, WHITE, e=.15, seg=32)
    tube([(1.72*cos(2*pi*i/32), 1.72*sin(2*pi*i/32), .06) for i in range(32)], .06, mat('FFE7AE', LIT), 6, True)
    cloud(1.62, 13, .42, .06)
    disc(1.05, .4, WHITE, z=.45, e=.12, seg=28)
    cloud(.98, 9, .32, .46, 1, 2)
    disc(.95, .08, SILVER, z=.84, seg=28)
    with at(z=.9, turn=35, size=1.42), hero():
        mannequin(.4, SILVER, lambda: jacket(ICE, SKY, h=1.42, puffy=True, hood=True, belt=SILVER), neck=1.42, r=.44)

# 뒤 오른쪽: 구름에서 솟은 둥근 옷걸이
with at(2.65, 3.45):
    way = flow([(-1.35, 0, .2), (-1.35, 0, 1.9), (-1.05, 0, 2.55), (-.5, 0, 2.7), (.5, 0, 2.7), (1.05, 0, 2.55), (1.35, 0, 1.9), (1.35, 0, .2)], 4)
    tube(way, .08, SILVER, 10)
    for s in (-1, 1):
        for x, y, q in ((-.22, -.1, .3), (.2, -.05, .33), (0, .2, .34)): ball(q, WHITE, s*1.3+x, y, q*.8, 12, .85)
    rail(2.2, 2.7, SILVER, [puffer(i) for i in range(3)], feet=False)
# 구름 소파와 거울
with at(-3.45, -1.9, 0, turn=90):
    sofa(2.7, WHITE, SILVER, ICE)
    for x, q in ((-1.0, .36), (-.4, .46), (.3, .5), (.95, .38)): ball(q, WHITE, x, .5, 1.42, 14, .85)
with at(-1.65, -2.9):
    t = tea_table(.6, .7, WHITE, SILVER)
    with at(z=t, turn=30): folded([SKY, WHITE], .8, SILVER)
with at(3.55, -3.45):
    cloud(.5, 7, .3)
    disc(.5, .75, WHITE, e=.1)
    disc(.72, .1, SILVER, z=.75)
    with at(z=.85, turn=35): folded([ICE, WHITE, SKY], 1.0, SILVER)

bumps = [(4.43, 4.5)]
for x, r in ((3.6, .75), (2.3, .7), (1.0, .72), (-.3, .7)):
    bumps += [(x+r*cos(pi*i/8), 4.5+r*.62*sin(pi*i/8)) for i in range(1, 8)]
bumps += [(-2.4+1.35*cos(pi*i/10), 4.55+.9*sin(pi*i/10)) for i in range(1, 10)]+[(-4.1+.36*cos(pi*i/4), 4.5+.3*sin(pi*i/4)) for i in range(1, 4)]+[(-4.5, 4.5)]
CLOUD = smooth([(-.7, -.5), (0, -.54), (.7, -.5), (1.04, -.2), (.96, .2), (.66, .3), (.5, .56), (.12, .56), (-.05, .72), (-.42, .7), (-.62, .42), (-.95, .28), (-1.04, -.18)], 3)
finish('mung', floor=lambda: floor(WHITE, [ICE, mat('DDEAF3')], 5, SILVER), wall=lambda: (back_wall(SKY, SILVER, ICE, bumps), wall_sign(CLOUD, SILVER, WHITE)))
