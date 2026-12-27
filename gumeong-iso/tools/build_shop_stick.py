"""막대기셋 (최고급): 커다란 나무 막대기 셋이 기대어 선 원뿔 천막. 아래에는 화로 탁자, 둘레에는 둥근 소파."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_cafe import *

WOOD, OAK, MOSS, COPPER = mat('8C5B38'), mat('C08E5A'), mat('2F6247'), mat('D08A5C', METAL)
LEAF, STONE, FIRE, CREAMY = mat('5E9A58'), mat('A79F93'), mat('FFB347', LIT), mat('F6E8CC')

L = 3.0
with counter(-2.2, 2.35, -90, L):
    box(COUNTER_D-.05, L-.05, 1.56, OAK, .12)
    with at(COUNTER_D/2-.03, 0, 0, turn=90):
        for i in range(9): tube([(-1.3+i*.325, 0, .1), (-1.3+i*.325, 0, 1.45)], .11, WOOD if i % 3 else COPPER, 7)
    counter_top(MOSS, r=.16, ret=False, length=L)
    with at(-.1, .1, COUNTER_H): register('8C5B38')
    with at(.32, 1.0, COUNTER_H): reader('D08A5C')
    with at(-.02, -.88, COUNTER_H, turn=-90, size=.92): machine(COPPER)

# 막대기 셋과 화로
C = (1.05, -.35)
with at(*C):
    disc(2.45, .07, STONE, e=.02, seg=40)
    for i in range(11):
        a, r = 2.4*i, .7+1.5*(i/11)**.5
        disc(.3+.06*sin(i*3), .03, mat('B8B0A3'), r*cos(a), r*sin(a), .062, .01, 9)
    with hero():
        for i in range(3):      # 셋이 서로 기대어 위에서 엇갈린다
            a = radians(100+120*i)
            foot, top = Vector((2.05*cos(a), 2.05*sin(a), .12)), Vector((-.42*cos(a), -.42*sin(a), 5.0))
            pts = [foot.lerp(top, k/5)+Vector((.05*sin(k*2+i), .05*cos(k*2+i), 0)) for k in range(6)]
            tube(pts, [.24, .23, .21, .2, .18, .15], (WOOD, OAK, WOOD)[i], 12)
            with at(*(top+Vector((0, 0, .02)))): ball(.15, CREAMY, 0, 0, 0, 10, .5)
        for z in (4.02, 4.16, 4.3): tube([(.34*cos(2*pi*k/14), .34*sin(2*pi*k/14), z) for k in range(14)], .075, CREAMY, 6, True)
        tube([(0, 0, 4.1), (0, 0, 3.05)], .03, COPPER, 6)
        lathe([(.06, 3.1), (.12, 3.05), (.42, 2.7), (.38, 2.7), (.05, 3.0)], COPPER, 18)
        ball(.15, mat('FFE7AE', LIT), 0, 0, 2.75, 10)
    lathe([(.95, 0), (1.0, .06), (1.0, .5), (.95, .56), (.6, .56), (.55, .42), (.01, .42)], STONE, 24, 0, 0)
    tube([(.98*cos(2*pi*i/24), .98*sin(2*pi*i/24), .56) for i in range(24)], .07, COPPER, 7, True)
    for i in range(3):
        with at(0, 0, .5, turn=60*i): tube([(-.36, 0, 0), (.36, 0, .06)], .09, WOOD, 7)
    for x, y, r, h in ((0, 0, .2, .62), (.2, .1, .13, .42), (-.17, -.12, .14, .45)):
        lathe([(r*.6, .5), (r, .5+h*.28), (r*.55, .5+h*.7), (.01, .5+h)], FIRE, 10, x, y)
# 화로를 감싸는 둥근 소파 (뒤쪽 오른편)
with at(*C):
    n = 7
    for i in range(n):
        a = radians(18+68*i/(n-1))
        with at(2.92*cos(a), 2.92*sin(a), 0, turn=a*180/pi-90):
            box(.66, 1.0, .3, WOOD, .06, .03, z=.05)
            box(.64, .98, .3, MOSS, .1, .09, z=.33)
            box(.64, .32, 1.05, MOSS, .1, .1, y=.42, z=.4)
# 통나무 의자
for a in (200, 250, 300):
    with at(C[0]+1.95*cos(radians(a)), C[1]+1.95*sin(radians(a))):
        disc(.36, .5, WOOD, z=.07, e=.05, seg=14); disc(.37, .13, COPPER, z=.52, e=.05, seg=14)
with at(-3.3, -2.55, 0, turn=90): sofa(2.4, MOSS, COPPER, OAK)
with at(-1.75, -3.1):
    h = round_table(.55, OAK, WOOD, .82)
    with at(-.15, .1, h): mug(CREAMY)
    with at(.2, -.12, h): cake(COFFEE, CREAMY)


def wall():
    back_wall(OAK, WOOD, WOOD, [(4.5, 4.5), (-.4, 4.5), (-2.35, 5.35), (-4.3, 4.5), (-4.5, 4.5)])
    for i in range(8): tube([(.02+i*.125, 4.2, .75), (.02+i*.125, 4.2, 3.95)], .045, OAK if i % 2 else COPPER, 6)
    wall_sign([(1.0, -.5), (1.1, 0), (1.0, .5), (-1.0, .5), (-1.1, 0), (-1.0, -.5)], COPPER, CREAMY)
    for x in (1.85, 3.2):       # 벽을 타고 내려온 덩굴
        for k in range(30):
            u, v = (k*7 % 5)/4, k/30
            ball(.21+.05*sin(k*2.1), LEAF if k % 3 else MOSS, x-.44+.88*u, 4.18, 4.05-(1.5+.9*abs(sin(k%5*1.9+x)))*v, 8, .7)


finish('stick', floor=lambda: floor(WOOD, [OAK, mat('B98652')], 7, COPPER), wall=wall)
