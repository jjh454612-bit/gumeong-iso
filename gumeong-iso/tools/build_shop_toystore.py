"""장난감 가게 (한 자리): 가운데 태엽 로봇과 둘레를 도는 기차. 선물상자 속 곰인형, 나무 블록 성, 뒤쪽에 비행기·흔들목마·고리탑."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *

STEEL, STEEL2, RED, YELLOW = mat('7FA3B0'), mat('5F8594'), mat('D65A52'), mat('F0CC68')
BLUE, CREAM, WOOD, BROWN = mat('6FAFC6'), mat('FBF1DC'), mat('DDB07C'), mat('A9744A')
TAN, DARK, GOLD, WHITE = mat('E3BE92'), mat('4C4A50'), mat('D9A93F', METAL), mat('FFFFFF')
C3 = [RED, YELLOW, BLUE]

# ---- 계산대 ----
L = 3.6
with counter(-2.25, 1.75, 0, L):
    box(COUNTER_D-.08, L-.1, 1.56, YELLOW, .3, .06, seg=5)
    box(COUNTER_D+.02, L, .3, RED, .33, .06, seg=5)
    for i in range(3): box(.1, .86, .74, (CREAM, RED, BLUE)[i], .1, .03, x=COUNTER_D/2-.05, y=-1.08+1.08*i, z=.5)
    counter_top(CREAM, r=.35, ret=False, length=L)
    with at(-.1, -.15, COUNTER_H): register('8DA0A8')
    with at(.3, -1.15, COUNTER_H): reader('F0CC68')
    with at(.2, 1.2, COUNTER_H):      # 작은 팽이
        lathe([(.02, 0), (.3, .22), (.3, .3), (.05, .36), (.05, .55), (.01, .57)], RED, 14); lathe([(.31, .24), (.315, .28), (.29, .29)], YELLOW, 14)

# ---- 태엽 로봇 ----
CX, CY = .95, .75
def robot():
    for s in (-1, 1):
        box(.72, 1.05, .42, RED, .16, .1, x=s*.46, y=-.14, seg=4)
        box(.46, .46, .95, STEEL2, .1, .05, x=s*.44, z=.36)
        box(.52, .52, .1, STEEL, .1, .03, x=s*.44, z=.72)
    box(1.75, 1.15, 1.55, STEEL, .16, .1, z=1.22, seg=4)
    box(1.12, .1, .74, YELLOW, .1, .04, y=-.57, z=1.8)      # 가슴 계기판
    box(.94, .1, .56, CREAM, .07, .03, y=-.61, z=1.89)
    tube([(.33*cos(pi*i/8), -.67, 2.0+.33*sin(pi*i/8)) for i in range(9)], .03, RED, 5)
    tube([(0, -.68, 2.0), (.17, -.68, 2.24)], .03, DARK, 5)
    for i in range(4):
        with at(-.42+.28*i, -.6, 1.52, tilt=90): disc(.09, .09, (RED, YELLOW, BLUE, RED)[i], z=-.03, e=.02, seg=10)
    for s in (-1, 1):       # 팔
        ball(.3, STEEL2, s*.98, 0, 2.45, 12)
        tube([(s*1.0, 0, 2.42), (s*1.2, -.06, 1.95), (s*1.18, -.34, 1.5)], [.2, .19, .18], STEEL, 10)
        ball(.24, STEEL2, s*1.2, -.06, 1.95, 10)
        with at(s*1.18, -.4, 1.4, tilt=30):
            disc(.25, .2, RED, z=-.14, seg=12)
            tube([(.2*cos(a), 0, -.2+.2*sin(a)) for a in [pi*(.75+1.5*i/8) for i in range(9)]][:4], .09, RED, 6)
            tube([(.2*cos(a), 0, -.2+.2*sin(a)) for a in [pi*(.75+1.5*i/8) for i in range(9)]][5:], .09, RED, 6)
    disc(.34, .2, YELLOW, z=2.75, seg=16)
    box(1.36, 1.1, 1.06, STEEL, .16, .1, z=2.9, seg=4)
    for s in (-1, 1):
        with at(s*.3, -.55, 3.52, tilt=90):
            disc(.23, .1, YELLOW, z=-.03, e=.03, seg=16); disc(.15, .14, RED, z=-.03, e=.05, seg=14)
        ball(.05, WHITE, s*.3-.05, -.68, 3.58, 4)
        with at(s*.68, 0, 3.44, lean=90): disc(.24, .2, RED, z=-.1, e=.04, seg=14)
    box(.78, .1, .26, CREAM, .06, .03, y=-.55, z=3.02)       # 웃는 듯한 이
    for i in range(4): box(.03, .03, .22, DARK, .01, .008, x=-.24+.16*i, y=-.605, z=3.04)
    lathe([(.34, 3.94), (.3, 4.05), (.12, 4.12), (.05, 4.14), (.05, 4.42), (.01, 4.43)], YELLOW, 16)
    ball(.15, RED, 0, 0, 4.5, 12)
    with at(-.86, .32, 2.1, turn=0):       # 옆구리 태엽
        tube([(0, 0, 0), (-.62, 0, 0)], .08, GOLD, 8)
        for z in (-.33, .33): tube([(-.62, .27*cos(2*pi*i/14), z+.27*sin(2*pi*i/14)) for i in range(14)], .09, GOLD, 6, True)


with at(CX, CY):
    disc(1.28, .42, CREAM, e=.06, seg=28); disc(1.31, .1, YELLOW, z=.06, e=.03, seg=28); disc(1.31, .1, RED, z=.3, e=.03, seg=28)
    # 둥근 철길
    for r in (1.62, 1.96): tube([(r*cos(2*pi*i/32), r*sin(2*pi*i/32), .1) for i in range(32)], .035, DARK, 5, True)
    for i in range(22):
        with at(turn=360/22*i): box(.56, .13, .06, BROWN, .02, .015, x=1.79, seg=1)
    for k, a in enumerate((-62, -39, -16)):       # 기관차가 앞
        with at(turn=a), at(1.79, 0, .13, turn=-90+180):
            c = (BLUE, YELLOW, RED)[2-k] if k < 2 else BLUE
            for sx in (-1, 1):
                for x in (-.18, .18):
                    with at(x, sx*.2, .1, tilt=90): disc(.1, .07, DARK, z=-.035, e=.02, seg=8)
            box(.62, .38, .12, RED if k == 2 else c, .05, .03, z=.1)
            if k == 2:
                with at(-.02, 0, .37, lean=90): disc(.16, .34, BLUE, z=0, seg=12)
                box(.26, .38, .42, RED, .05, .03, x=-.16, z=.2); box(.36, .46, .07, YELLOW, .05, .03, x=-.16, z=.6)
                lathe([(.06, .45), (.07, .6), (.11, .68), (.01, .69)], YELLOW, 10, .2)
            else:
                box(.56, .38, .3, c, .06, .03, z=.2)
                ball(.13, C3[k], -.1, 0, .54, 8); ball(.12, C3[(k+1) % 3], .13, 0, .53, 8)
    with at(z=.42, turn=45), hero(): robot()

# ---- 뒤쪽: 비행기, 흔들목마, 고리탑 ----
def plinth(w, d, h, c, top):
    box(w, d, h, CREAM, .1, .05); box(w+.06, d+.06, .12, c, .12, .04, z=h-.1)
    return h+.02


with at(3.25, -2.75):
    z = plinth(1.35, 1.35, .7, YELLOW, YELLOW)
    with at(0, 0, z+.4, turn=28, tilt=6, size=.9):
        lathe_pts = [(.02, -.72), (.12, -.66), (.2, -.3), (.27, .2), (.27, .5), (.2, .62), (.02, .64)]
        with at(tilt=90): lathe(lathe_pts, YELLOW, 14)
        box(2.0, .46, .08, RED, .2, .03, y=-.24, z=.02, seg=4)
        box(.8, .26, .07, RED, .12, .03, y=.62, z=.05); box(.07, .3, .36, RED, .1, .03, y=.62, z=.08)
        with at(0, -.65, 0, tilt=90): disc(.09, .12, BLUE, seg=10)
        for a in (20, 110): 
            with at(0, -.74, 0, lean=a): box(.72, .04, .11, BLUE, .05, .015, z=-.055)
        ball(.18, BLUE, 0, .05, .24, 10)
        for s in (-1, 1):
            tube([(s*.2, -.25, -.1), (s*.3, -.25, -.34)], .035, DARK, 5)
            with at(s*.3, -.25, -.32, lean=90): disc(.1, .08, DARK, z=-.04, e=.02, seg=10)
with at(1.6, 3.7, 0, turn=20):
    z = plinth(1.75, .95, .32, RED, RED)
    with at(0, 0, z):
        for s in (-1, 1): tube([(-.78+1.56*i/10, s*.24, .06+.34*(2*i/10-1)**2) for i in range(11)], .055, RED, 6)
        for x in (-.4, .4): box(.1, .6, .08, YELLOW, .03, .02, x=x, z=.1)
        for x in (-.36, .36):
            for s in (-1, 1): tube([(x*.8, s*.13, .75), (x*1.1, s*.22, .14)], [.12, .08], WOOD, 7)
        with at(0, 0, .82, lean=90): lathe([(.05, -.5), (.24, -.42), (.27, 0), (.25, .38), (.05, .48)], WOOD, 12)
        tube([(.32, 0, .9), (.52, 0, 1.25), (.58, 0, 1.42)], [.2, .17, .15], WOOD, 9)
        tube([(.5, 0, 1.46), (.72, 0, 1.36), (.86, 0, 1.27)], [.17, .14, .11], WOOD, 9)
        tube([(.18, 0, 1.12), (.33, 0, 1.4), (.46, 0, 1.66)], [.08, .12, .08], BROWN, 7)
        for s in (-1, 1): lathe([(.06, 1.55), (.05, 1.68), (.01, 1.76)], WOOD, 7, .48, s*.1); ball(.035, DARK, .68, s*.13, 1.46, 6)
        tube([(-.42, 0, .92), (-.64, 0, .9), (-.72, 0, .6)], [.07, .11, .05], BROWN, 7)
        box(.46, .5, .14, RED, .1, .05, x=-.05, z=1.0)
with at(3.3, 3.35):
    z = plinth(1.05, 1.05, .6, BLUE, BLUE)
    disc(.44, .1, WOOD, z=z, seg=20)
    for i, c in enumerate((BLUE, YELLOW, RED, BLUE)):
        r = .36-.05*i
        tube([(r*cos(2*pi*k/15), r*sin(2*pi*k/15), z+.21+.2*i) for k in range(15)], .115, c, 6, True)
    disc(.1, .95, WOOD, z=z+.05, seg=10); ball(.16, RED, 0, 0, z+1.1, 10)

# ---- 앞쪽: 선물상자 곰인형 ----
def bear(s, c, t=0):
    with at(size=s, turn=t):
        ball(.4, c, 0, 0, .32, 8, .95); ball(.36, c, 0, -.03, .92, 10, .92)
        for k in (-1, 1):
            ball(.13, c, k*.27, .02, 1.2, 6); ball(.075, TAN, k*.27, -.09, 1.2, 6)
            ball(.14, c, k*.38, -.16, .5, 6, 1.2); ball(.045, DARK, k*.13, -.34, .99, 4)
        ball(.17, TAN, 0, -.29, .84, 8, .8); ball(.055, DARK, 0, -.45, .9, 6)


with at(-2.75, -2.75):
    box(2.5, 2.1, 1.05, CREAM, .1, .05, seg=4); box(2.6, 2.2, .16, RED, .12, .05, z=.95, seg=4)
    box(2.3, 1.9, .06, BROWN, .08, .02, z=1.08)
    box(.34, 2.16, .98, RED, .03, .02); box(2.56, .34, .98, RED, .03, .02)
    for x, y, t in ((0, -1.12, 0), (1.32, 0, 90)):
        with at(x, y, .66, turn=t):
            for k in (-1, 1): tube([(0, 0, 0), (k*.3, -.06, .2), (k*.46, -.05, .02), (k*.28, -.05, -.12), (0, 0, 0)], [.05, .1, .1, .1, .05], RED, 6); tube([(0, 0, 0), (k*.22, -.05, -.42)], [.05, .09], RED, 6)
            ball(.12, RED, 0, -.06, 0, 8)
    for x, y, s, c, t in ((-.15, .5, 1.2, BROWN, 4), (-.72, -.35, .8, TAN, -12), (.05, -.42, .85, BROWN, 6), (.75, -.3, .82, WOOD, 14), (.78, .5, .85, TAN, 10)):
        with at(x, y, 1.08): bear(s, c, t)

# ---- 앞쪽: 나무 블록 성 ----
def roof(w, c, x, y, z, d=.5):
    with at(x, y, z): slab([(-w/2, 0), (w/2, 0), (0, w*.52)], d, c, .04)


with at(1.05, -2.95):
    disc(1.55, .08, YELLOW, seg=28); disc(1.43, .1, CREAM, seg=28)
    with at(z=.1, turn=12):
        for i, (x, y, z, w, h, c) in enumerate(((-.62, .35, 0, .56, .56, BLUE), (-.62, .35, .56, .5, .5, YELLOW), (.42, .4, 0, .56, .56, RED), (.42, .4, .56, .5, .5, WOOD),
                                                (-.1, .38, 1.06, 1.6, .24, BLUE), (-.95, -.4, 0, .5, .5, RED), (.98, -.1, 0, .5, .5, YELLOW), (.45, -.5, 0, .52, .52, BLUE), (-.3, -.75, 0, .46, .46, WOOD))):
            with at(x, y, z, turn=(0, 4, -5, 6, 2, 18, -14, 9, 30)[i]): box(w, .52, h, c, .07, .04, seg=2)
        with at(-.1, .38, 1.3): box(.62, .5, .5, WOOD, .07, .04)
        roof(.86, RED, -.1, .38, 1.8)
        lathe([(.22, 1.3), (.22, 1.72), (.2, 1.74)], RED, 14, .5, .38); lathe([(.27, 1.74), (.03, 2.2), (.01, 2.2)], YELLOW, 14, .5, .38)
        lathe([(.26, .52), (.03, 1.05), (.01, 1.05)], YELLOW, 14, .45, -.5); roof(.56, YELLOW, -.95, -.4, .5, .46)
        ball(.24, RED, .15, -1.05, .24, 12)

# ---- 앞 오른쪽: 돛단배와 물놀이 공 ----
with at(-.3, 3.75):
    z = plinth(1.3, 1.1, .8, BLUE, BLUE)
    with at(0, 0, z, turn=20):
        skin([[(x*w, y*w2, h) for x, y in ((-.62, 0), (-.45, -.24), (.2, -.27), (.72, 0), (.2, .27), (-.45, .24))] for w, w2, h in ((.55, .5, .02), (.9, .9, .2), (1, 1, .32), (.92, .86, .34))], BLUE)
        tube([(.05, 0, .3), (.05, 0, 1.5)], .035, WOOD, 6)
        slab([(.12, .45), (.62, .45), (.12, 1.4)], .05, CREAM, .015); slab([(0, .5), (-.45, .5), (0, 1.25)], .05, RED, .015)
with at(1.95, -4.05, 0):
    for i in range(6):
        with at(0, 0, .36, turn=60*i+15, tilt=0):
            skin([[(.36*sin(pi*j/8)*cos(a), .36*sin(pi*j/8)*sin(a), -.36*cos(pi*j/8)) for j in range(9)] for a in (0, pi/9, 2*pi/9, pi/3)], (RED, CREAM, BLUE, CREAM, YELLOW, CREAM)[i], False)

# ---- 간판: 알록달록 블록 ----
sign(rr(2.3, .8, .16, 3), RED, CREAM, YELLOW)
with piece(2), at(*SIGN, turn=45):
    top = 1.65+.8
    for x, c, k in ((-.8, BLUE, 0), (-.44, YELLOW, 1), (.75, RED, 2)):
        with at(x, 0, top, turn=0):
            if k == 1: ball(.18, c, 0, 0, .16, 10)
            else: box(.32, .3, .32, c, .06, .04)
    roof(.44, YELLOW, -.8, 0, top+.31, .28)

finish('toystore', floor=lambda: floor(mat('EBD6AE'), [mat('FFF6E3'), mat('FBEBCB')], 6))
