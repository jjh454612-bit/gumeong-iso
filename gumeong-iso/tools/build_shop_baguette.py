"""서울바게뜨 (고급): 기와지붕 화덕이 있는 옛 서울 빵집. 길쭉한 빵이 통에 꽂히고 둥근 빵이 평상 바구니에 쌓인다."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_cafe import *
import shop_kit

WOOD, OAK, CRUST, SOFT = mat('7B4E33'), mat('B07A4B'), mat('D9964C'), mat('EFC27E')
BRICK, CLAY, TILE, RIDGE = mat('C4704A'), mat('DDA27A'), mat('4C5561'), mat('6A7480')
FIRE, STONE, IVORY, BASKET = mat('FFB347', LIT), mat('CFC6B6'), mat('F7EBD2'), mat('CDA065')


def baguette(l, lean=0):
    """길쭉한 빵. 세워진 방향 z"""
    n = 7
    tube([(0, 0, l*i/(n-1)) for i in range(n)], [.05, .12, .145, .15, .145, .12, .05], CRUST, 9)
    for i in range(3):
        with at(0, 0, l*(.27+.22*i), lean=0): tube([(-.09, -.115, -.06), (0, -.15, 0), (.09, -.115, .06)], .035, SOFT, 5)


def roll(r, c=None):
    ball(r, CRUST if c is None else c, 0, 0, r*.5, 12, .68)
    tube([(-r*.45, 0, r*1.08), (0, 0, r*1.19), (r*.45, 0, r*1.08)], r*.13, SOFT, 5)


def basket(r, h, breads):
    lathe([(r*.85, 0), (r, h*.5), (r*1.05, h), (r*.95, h), (r*.85, h*.6), (.01, h*.6)], BASKET, 18)
    for z in (.3, .95): tube([(r*(.93+.12*z)*cos(2*pi*i/18), r*(.93+.12*z)*sin(2*pi*i/18), h*z) for i in range(18)], .045, OAK, 6, True)
    for i in range(breads):
        a = 2*pi*i/max(1, breads-1)
        k = 0 if i == breads-1 else r*.52
        with at(k*cos(a), k*sin(a), h*.62+(.14 if k == 0 else 0), turn=40*i): roll(r*.42, (CRUST, SOFT)[i % 2])


L = 3.2
with counter(-2.3, -1.9, 0, L):
    box(COUNTER_D-.04, L-.04, 1.56, WOOD, .08)
    with at(COUNTER_D/2-.02, 0, 0, turn=90):       # 문살 무늬
        for x in (-1.05, 0, 1.05):
            box(.92, .05, 1.02, IVORY, .03, .015, x=x, z=.28)
            frame(.92, 1.02, .045, OAK, .03, y=-.03, z=.79, x=x)
            for k in (-.17, .17): tube([(x+k, -.04, .3), (x+k, -.04, 1.28)], .025, OAK, 5)
            for z in (.62, .96): tube([(x-.44, -.04, z), (x+.44, -.04, z)], .025, OAK, 5)
    counter_top(OAK, r=.1, ret=False, length=L)
    with at(-.1, -.1, COUNTER_H): register('4C5561')
    with at(.32, -.95, COUNTER_H): reader('B07A4B')
    with at(.05, .95, COUNTER_H): basket(.5, .36, 6)

# 기와지붕을 얹은 화덕
with at(-2.2, 2.6, 0, turn=14):
    box(2.7, 2.1, .42, STONE, .12, .06)
    box(2.4, 1.8, 1.75, BRICK, .1, .05, z=.4)
    for z in (.75, 1.1, 1.45, 1.8):
        for i in range(4): box(.42, .04, .2, CLAY, .03, .015, x=-.96+.62*i+(.18 if z in (1.1, 1.8) else 0), y=-.905, z=z, seg=1)
    door = [(.62, 0), (.62, .55)]+[(.62*cos(pi*i/10), .55+.45*sin(pi*i/10)) for i in range(1, 10)]+[(-.62, .55), (-.62, 0)]
    slab([(x*1.25, .62+z*1.18) for x, z in door], .14, STONE, .04, -.93)
    slab([(x, .7+z) for x, z in door], .15, mat('5A2C1C'), .01, -.95)
    for x, h, r in ((-.28, .5, .17), (.02, .72, .2), (.3, .46, .16)): lathe([(r*.6, .72), (r, .72+h*.3), (r*.5, .72+h*.7), (.01, .72+h)], FIRE, 10, x, -1.0)
    # 지붕: 처마 끝이 들린 기와
    n = 10
    def eave(y, z, lift): return [(-1.75+3.5*i/n, y, z+lift*(abs(i-n/2)/(n/2))**2.2) for i in range(n+1)]
    for s in (-1, 1):
        rows = [eave(0, 3.28, .1), eave(s*.55, 2.8, .12), eave(s*1.05, 2.48, .18), eave(s*1.45, 2.3, .28)]
        m = shop_kit._stack[-1]
        up = [[shop_kit.bm.verts.new(m @ Vector(p)) for p in r] for r in rows]
        dn = [[shop_kit.bm.verts.new(m @ Vector((p[0], p[1], p[2]-.16))) for p in r] for r in rows]
        made = []
        for grid in (up, dn):
            for a, b in zip(grid, grid[1:]):
                for i in range(n): made.append(shop_kit.bm.faces.new((a[i], a[i+1], b[i+1], b[i])))
        for i in range(n): made.append(shop_kit.bm.faces.new((up[-1][i], up[-1][i+1], dn[-1][i+1], dn[-1][i])))
        for k in range(3):
            for i in (0, n): made.append(shop_kit.bm.faces.new((up[k][i], up[k+1][i], dn[k+1][i], dn[k][i])))
        for f in made: f.material_index, f.smooth = TILE, True
        for i in range(n): made.append(shop_kit.bm.faces.new((up[0][i], up[0][i+1], dn[0][i+1], dn[0][i]))); made[-1].material_index = TILE
        bmesh.ops.recalc_face_normals(shop_kit.bm, faces=made)
        for i in range(n+1): tube([tuple(Vector(r[i])+Vector((0, 0, .03))) for r in rows], .085, RIDGE, 6)
    tube([tuple(Vector(p)+Vector((0, 0, .1))) for p in eave(0, 3.3, .14)], .15, RIDGE, 8)
    for s in (-1, 1): ball(.21, RIDGE, s*1.75, 0, 3.55, 10)
    box(2.2, 1.6, .5, BRICK, .1, .05, z=2.0)

# 길쭉한 빵을 꽂은 통들
for x, y, r, k in ((.75, 3.4, .5, 7), (1.95, 3.55, .42, 5)):
    with at(x, y):
        lathe([(r*.85, 0), (r, .12), (r*1.05, .85), (r*.95, .85), (r*.9, .4), (.01, .4)], OAK, 18)
        for z in (.2, .7): tube([(r*(1.0+.05*z)*cos(2*pi*i/18), r*(1.0+.05*z)*sin(2*pi*i/18), z) for i in range(18)], .035, TILE, 6, True)
        for i in range(k):
            a = 2*pi*i/k
            with at(r*.5*cos(a), r*.5*sin(a), .42, turn=a*180/pi, lean=13): baguette(1.35+.15*(i % 3))
# 빵 바구니를 올린 평상 두 단
with at(3.0, .85, 0, turn=0):
    box(1.5, 3.0, .12, OAK, .06, .04, z=.62)
    for k in range(5): box(1.46, .06, .03, WOOD, .02, .01, y=-1.2+.6*k, z=.735, seg=1)
    for sx in (-1, 1):
        for sy in (-1, 1): box(.18, .18, .64, WOOD, .04, .02, x=sx*.55, y=sy*1.25)
    for y in (-.95, 0, .95):
        with at(0, y, .75): basket(.47, .32, 5+int(y == 0))
# 손님 자리: 낮은 소반과 방석
with at(1.2, -2.45):
    disc(.82, .13, WOOD, z=.52, e=.05, seg=24)
    for i in range(4): 
        a = pi/4+pi/2*i
        tube(flow([(.6*cos(a), .6*sin(a), .55), (.72*cos(a), .72*sin(a), .3), (.55*cos(a), .55*sin(a), .06)], 3), .07, WOOD, 6)
    with at(-.3, .2, .65): mug(IVORY)
    with at(.32, .18, .65): mug(IVORY)
    with at(.05, -.32, .65, turn=20):
        disc(.36, .05, IVORY, seg=18)
        with at(-.3, 0, .16, lean=90): baguette(.62)
    for a, c in ((10, '8FA9C4'), (130, 'D98C7F'), (250, '9DB98A')):
        with at(1.4*cos(radians(a)), 1.4*sin(radians(a)), 0, turn=a):
            box(.85, .85, .2, mat(c), .18, .09); box(.6, .6, .04, IVORY, .14, .02, z=.19)
board = [(1.02, -.45), (1.02, .3), (1.22, .52), (.6, .56), (0, .6), (-.6, .56), (-1.22, .52), (-1.02, .3), (-1.02, -.45)]
sign(board, TILE, IVORY, WOOD, plate_inset=.15)
finish('baguette', floor=lambda: floor(STONE, [IVORY, mat('E6D8BE'), mat('DDCBAC')], 6))
