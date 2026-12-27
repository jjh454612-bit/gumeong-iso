"""두개다방 (고급): 뭐든지 두 개씩. 거울에 비춘 것처럼 양쪽이 똑같다."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_cafe import *

RED, COAL, GOLD, GREY = mat('C8383D'), mat('3C3A40'), mat('D9B26A', METAL), mat('55535B')
GREEN, ROSE = mat('5C9E5F'), mat('F3A9AC')

L = 2.35
for s in (-1, 1):
    with counter(-2.05, s*2.75, 0, L):
        if s < 0: staff(-1.36, .1)
        box(COUNTER_D, L, 1.56, COAL, .12)
        with at(COUNTER_D/2, 0, 0, turn=90):
            for x in (-.55, .55):
                box(.95, .06, 1.0, GREY, .06, .025, x=x, z=.3)
                frame(.8, .84, .022, GOLD, .05, y=-.035, z=.8, x=x)
        for z in (0, 1.4): box(COUNTER_D+.05, L+.05, .13, GOLD, .14, z=z)
        counter_top(RED, r=.18, ret=False, length=L)
        with at(-.1, -s*.2, COUNTER_H): register('C8383D')
        with at(.32, -s*.93, COUNTER_H): reader('D9B26A')
        with at(-.3, s*.8, COUNTER_H, turn=-90, size=.78): machine(RED, row=(-.25, .25))
# 가운데 큰 진열장 하나, 안에는 케이크가 두 줄
with at(-2.05, 0, 0, turn=90):
    case(2.75, COAL, GOLD, ((ROSE, CREAM), (ROSE, CREAM), (COFFEE, RED), (COFFEE, RED)), 2, 1.15, .62)

for s in (-1, 1):
    with at(1.35, s*2.3):
        with at(0, 1.35): sofa(2.1, RED, GOLD)
        with at(0, -1.35, turn=180): sofa(2.1, RED, GOLD)
        box(1.5, .82, .12, COAL, .1, .05, z=.72)
        box(1.55, .87, .07, GOLD, .12, .03, z=.7)
        for sx in (-1, 1): box(.12, .6, .72, COAL, .04, .02, x=sx*.55)
        for x in (-.35, .35):
            with at(x, 0, .84): mug(CREAM, 1.05)
    # 가로등과 화분
    with at(3.75, s*3.75):
        lathe([(.34, 0), (.34, .1), (.16, .2), (.08, .5), (.07, 2.6), (.16, 2.68), (.01, 2.7)], COAL, 14)
        lathe([(.2, 2.7), (.3, 3.2), (.01, 3.22)], mat('FFE7AE', LIT), 10)
        lathe([(.38, 3.18), (.36, 3.26), (.12, 3.5), (.01, 3.56)], COAL, 10)
        for i in range(4): tube([(.2*cos(pi/2*i), .2*sin(pi/2*i), 2.7), (.31*cos(pi/2*i), .31*sin(pi/2*i), 3.2)], .025, COAL, 5)
    with at(3.75, s*.62):
        box(.85, .85, .5, CREAM, .1, .05); box(.9, .9, .1, GOLD, .12, .03, z=.42)
        for x, y, r in ((-.18, -.15, .3), (.2, -.1, .28), (0, .2, .33), (0, 0, .34)): ball(r, GREEN, x, y, .62+r*.5, 10)
outline = rr(1.95, 1.1, .16, 3)
sign(outline, RED, CREAM, COAL, spot=(-.15, 3.7, 0))
finish('dugae', floor=lambda: floor(COAL, [RED, mat('B02E35'), GREY], 6))
