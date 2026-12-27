"""스와로보드 · 보통. 모서리를 도는 나무 판자 갤러리."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *

WOOD, EDGE = mat('E9BD8C'), mat('BD8959')
SKY, WHITE = mat('92C7DE'), mat('F4FBFF')
ICE, BLUE = mat('C0EDFF', GLOSS), mat('69B9E4', GLOSS)
SILVER = mat('709EBE', METAL)


def crystal(r, h, slope=0):
    # 면마다 빛깔이 다른 육각 수정
    start = len(bm.faces)
    profile = [(r*.65, 0), (r, h*.16), (r, h*.72), (r*.08, h)]
    skin([[(z*slope+a*cos(i*pi/3), a*sin(i*pi/3), z) for i in range(6)]
          for a,z in profile], ICE)
    bm.faces.ensure_lookup_table()
    for i, f in enumerate(bm.faces[start:start+18]):
        f.smooth = False
        f.material_index = (BLUE, ICE, SKY, ICE, WHITE, ICE)[(i+i//6)%6]


def cluster():
    crystal(.45, 2.4)
    for i, h in enumerate((1.52, 1.2, 1.72, 1.35, .82, 1.06)):
        with at(turn=i*60+12):
            with at(.48): crystal(.26, h, .25)


def ring():
    tube([(.28*cos(i*pi/9), 0, .35+.28*sin(i*pi/9)) for i in range(18)], .07, SILVER, 7, True)
    with at(z=.61):
        crystal(.2, .34)


def necklace(body):
    loft([(0,.64,.45,.19), (.1,.74,.49,.22), (.6,1.06,.62,.3),
          (.7,1.04,.6,.29), (.85,.68,.47,.22), (1,.56,.4,.19)], body)
    path = flow([(-.29,.08,.94), (-.35,-.19,.79), (-.23,-.31,.55),
                 (0,-.34,.4), (.23,-.31,.55), (.35,-.19,.79), (.29,.08,.94),
                 (0,.22,.87), (-.29,.08,.94)], 3)
    tube(path[:-1], .043, SILVER, 6, True)
    for x,y,z in path[1:18:2]:
        ball(.071, BLUE, x,y,z,8)
    with at(0,-.39,.46, tilt=180):
        crystal(.19,.37)


L = 2.85
with counter(-1.91, -2.62, 14, L):
    staff(-1.36, 0)
    box(1.31,L,1.56,WOOD,.21,.06)
    box(1.36,L+.05,.19,SKY,.23)
    counter_top(WOOD, ret=False, length=L)
    with at(.655, 0, turn=90):
        for x in (-.86,0,.86):
            frame(.72,1.06,.047,SKY,.14,z=.86,x=x)
    with at(-.09,-.74,COUNTER_H): register('81AAC1')
    with at(.29,.83,COUNTER_H): reader('92BCD1')


def boards(w, n):
    for x in (-w/2+.09, w/2-.24):
        for y in (-.46,.46):
            box(.16,.16,n*1.32-.92,SKY,.05,.02,x=x,y=y,seg=2)
    for i in range(n):
        box(w,1.14,.18,WOOD,.09,.04,z=.34+1.32*i)
        box(w-.06,1.15,.036,EDGE,.08,.012,z=.38+1.32*i,seg=2)


sign(rr(1.92,1.08,.16), EDGE, WOOD, EDGE, height=3.34, spot=(-3.67,3.67,0))
with at(.65,3.64):
    boards(7.1, 2)
    for i in range(5):
        for j in range(2):
            with at((i-2)*1.34, 0, .52+j*1.32, turn=24):
                if (i+j)%2: necklace(WHITE if i%2 else SKY)
                elif j:
                    with at(size=.52): cluster()
                else: ring()
with at(-3.47,1.965,turn=90):
    boards(2.83, 2)
    for s in (-1,1):
        with at(.61*s,0,.52,turn=-22): ring()
        with at(.61*s,0,1.84,turn=-22): necklace(SKY if s<0 else WHITE)

with at(.7,.06):
    disc(1.03,.16,SKY)
    disc(.9,.77,WOOD,z=.16)
    disc(1.05,.15,SKY,z=.93)
    disc(.98,.09,WHITE,z=1.08)
    with at(z=1.17): cluster()

# 입구 한쪽의 나뭇가지 모양 귀걸이 걸이
with at(3.39,-3.3,turn=36):
    disc(.8,.14,WOOD)
    disc(.56,.08,SKY,z=.14)
    disc(.07,1.84,EDGE,z=.22,seg=12)
    ball(.115,WOOD,z=2.06)
    for z,w in ((.95,.72),(1.89,.56)):
        tube([(-w,0,z+.12),(0,0,z),(w,0,z+.12)],.052,WOOD)
        for s in (-1,1):
            x=s*(w-.09)
            tube([(x,0,z+.1),(x,0,z-.19)],.026,SILVER,6)
            with at(x,0,z-.17,tilt=180): crystal(.19,.48)

finish('swaro', limit=30000)
