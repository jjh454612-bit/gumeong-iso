"""집 일곱 채의 틀(바닥, 벽, 창, 문턱). 배치도는 shop3d/home/homes.json: 왼쪽 아래 구석이 (0,0), x 는 오른쪽 아래, y 는 뒤쪽. 가구는 따로 놓는다.
뒤쪽 벽은 Back(y 끝)과 Left(x=0)로 나뉘어 나온다(뒤에서 볼 때 숨기려고). 방 나누는 벽은 허리 높이."""
import sys; from pathlib import Path; sys.path.insert(0, str(Path(__file__).parent))
from home_kit import *
import random

HOMES = json.loads((root/'shop3d/home/homes.json').read_text(encoding='utf8'))
H, LOW, CURB, T = 5.8, 1.9, .8, .5
FLOORS = {'jang': (['F0CD74', 'EFC96C'], 2.5, 2.5, 'D9AE57'), 'oak': (['DDB27C', 'D6A971', 'E2BA87'], 4.0, 1.0, 'BE8F5B'),
          'walnut': (['8C5B3F', '835338', '956447'], 4.0, 1.0, '6B4330'), 'tile': (['EDF0EE', 'E6EBEA'], 1.5, 1.5, 'CBD3D3'),
          'stone': (['DAD3C6', 'D3CBBD'], 1.5, 1.5, 'BDB4A5'), 'marble': (['F6F3EE', 'F0ECE6'], 3.0, 3.0, 'D9D2C7'),
          'deck': (['BF8C5F', 'B78457'], 6.0, .8, '8D6242'), 'foyer': (['DCD6CC', 'D3CDC2'], 1.2, 1.2, 'B9B1A4')}


def cube(x0, y0, z0, x1, y1, z1, color):
    m = K._stack[-1]
    v = [K.bm.verts.new(m @ Vector((x, y, z))) for z in (z0, z1) for x, y in ((x0, y0), (x1, y0), (x1, y1), (x0, y1))]
    for q in ((3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)):
        K.bm.faces.new([v[i] for i in q]).material_index = color


def paving(x0, y0, x1, y1, kind, z):
    tones, a, b, gap = FLOORS[kind]
    g = .05
    quads([((x0+x1)/2, (y0+y1)/2, x1-x0, y1-y0)], mat(gap), z)
    ny = max(1, round((y1-y0)/b))
    ky = (y1-y0)/ny
    rows = {c: [] for c in tones}
    for j in range(ny):
        nx = max(1, round((x1-x0)/a))
        kx = (x1-x0)/nx
        cuts = [x0]+[x0+kx*(i+(.5 if b < a and j % 2 else 0)) for i in range(0 if b < a and j % 2 else 1, nx)]+[x1]
        for i, (p, q) in enumerate(zip(cuts, cuts[1:])):
            rows[tones[(i*2+j) % len(tones)]].append(((p+q)/2, y0+ky*(j+.5), q-p-g, ky-g))
    for c in tones: quads(rows[c], mat(c), z+.012)


def scene_out(w, z0, z1, kind, seed):
    """창밖 풍경: 앞면 -y 에 붙는 납작한 그림. 가운데가 x=0"""
    rnd = random.Random(seed)
    def plate(x0, a, x1, b, color, y):
        x0, x1 = max(x0, -w/2), min(x1, w/2)
        a, b = max(a, z0), min(b, z1)
        if x1-x0 < .03 or b-a < .03: return
        m = K._stack[-1]
        K.bm.faces.new([K.bm.verts.new(m @ Vector((x, y, z))) for x, z in ((x0, a), (x1, a), (x1, b), (x0, b))]).material_index = color
    night = kind == 'night'
    sky = ['3A3F78', '4F4C8C', '7A5F9C'] if night else ['CDEBF4', 'BFE3F0', 'B4DCEC']
    h = (z1-z0)/3
    for i in range(3): plate(-w/2, z1-h*(i+1), w/2, z1-h*i, mat(sky[i], (.6, 0, 1) if night else MATTE), .2)
    x = -w/2-rnd.random()*.6
    while x < w/2:
        k = rnd.uniform(1.1, 1.9) if night else rnd.uniform(1.6, 2.6)
        top = z0+(z1-z0)*(rnd.uniform(.35, .88) if night else rnd.uniform(.3, .68))
        if kind == 'alley': top = z0+(z1-z0)*.55
        c = rnd.choice(['2B2E57', '34365F', '262849']) if night else rnd.choice(['F0D9B8', 'E3B79B', 'D9CDBE', 'E9C9A0'])
        plate(x, z0, x+k, top, mat(c, (.6, 0, 1) if night else MATTE), .17)
        if not night: plate(x-.06, top, x+k+.06, top+.12, mat('B97F62', MATTE), .165)
        n = 3 if night else 2
        z = top-.42
        while z > z0+.1:
            for i in range(n):
                if night and rnd.random() < .45: continue
                s = k/(n*2+1)
                plate(x+s*(2*i+1), z-.05, x+s*(2*i+2), z+(.14 if night else .26), mat('FFD98A', LIT) if night else mat('A9D3DF'), .15)
            z -= .36 if night else .62
        x += k+(rnd.uniform(.02, .2) if night else rnd.uniform(.15, .6))
    if not night:
        x = -w/2+.4
        while x < w/2:
            r = rnd.uniform(.35, .6)
            pts = [(x+r*cos(a*pi/6), z0+r*1.1*max(0, sin(a*pi/6))) for a in range(7)]
            pts = [(min(w/2, max(-w/2, p)), min(z1, q)) for p, q in pts]
            m = K._stack[-1]
            K.bm.faces.new([K.bm.verts.new(m @ Vector((p, .13, q))) for p, q in pts]).material_index = LEAF
            x += rnd.uniform(1.4, 3.2)


def tall(home, side, length):
    """높은 벽. 안쪽 면이 -y 를 보게 만들고 x 는 0..length"""
    paints, wins = home['paint'][side], home['win'][side]
    rich = home.get('rich')
    span = lambda s, a, b: (a, b) if side == 'back' else (a, b)
    cuts = sorted({0, length}|{v for p in paints for v in p[:2]}|{v for q in wins for v in q[:2]})
    for a, b in zip(cuts, cuts[1:]):
        color = mat([p for p in paints if p[0] <= a and b <= p[1]][-1][2], MATTE)
        hole = next((q for q in wins if q[0] <= a and b <= q[1]), None)
        for z0, z1 in ([(0, hole[2]), (hole[3], H)] if hole else [(0, H)]): cube(a, 0, z0, b, T-.1, z1, color)
        if not hole or hole[2] > 1: cube(a, -.07, 0, b, .02, .32, WHITE if rich else WOOD)
        if rich: cube(a, -.06, H-.42, b, .02, H-.3, GOLD)
    e = T if side == 'back' else T
    box(length+2*T-.02, T, .22, CREAM, .08, .06, x=length/2, y=T/2-.02, z=H-.02)
    for n, (a, b, z0, z1) in enumerate(wins):
        w = b-a
        with at((a+b)/2, 0):
            scene_out(w, z0, z1, home['view'], n*7+len(home['id'])+(3 if side == 'back' else 0))
            f = mat('4A4B57') if home['view'] == 'night' else WOOD_D if home['view'] == 'alley' else WHITE
            frame(w+.1, z1-z0+.1, .13, f, .04, y=.0, z=(z0+z1)/2)
            k = max(1, round(w/3.2))
            for i in range(1, k): box(.14, .16, z1-z0, f, .04, .03, x=-w/2+w*i/k, y=.04, z=z0)
            if home['view'] == 'alley':     # 옛날 창살
                box(w, .14, .1, f, .03, .02, y=.04, z=(z0+z1)/2)
                for i in range(1, 6): box(.08, .1, z1-z0, f, .03, .02, x=-w/2+w*i/6, y=.06, z=z0)
            if z0 > 1: box(w+.5, .34, .14, f if home['view'] == 'alley' else WHITE, .06, .04, y=-.1, z=z0-.16)
    if home.get('paper'):          # 색 바랜 꽃무늬 벽지
        rnd = random.Random(5)
        for i in range(int(length/1.5)):
            for j in range(4):
                x, z = .9+1.5*i, .9+1.3*j+(.6 if i % 2 else 0)
                if z > H-.6 or any(a-.4 < x < b+.4 and z0-.5 < z < z1+.4 for a, b, z0, z1 in wins): continue
                m = K._stack[-1]
                for dx, dz, r, c in [(.17*cos(t*2*pi/5), .17*sin(t*2*pi/5), .13, 'EBA99A') for t in range(5)]+[(.34, -.2, .1, 'B9C79A'), (-.34, -.16, .1, 'B9C79A'), (0, 0, .09, 'F3D07C')]:
                    K.bm.faces.new([K.bm.verts.new(m @ Vector((x+dx+r*cos(t*pi/3), -.012-(.006 if c == 'F3D07C' else 0), z+dz+r*sin(t*pi/3)))) for t in range(6)]).material_index = mat(c, MATTE)


def inside(home):
    W, D, walls = home['w'], home['d'], home['walls']
    body, cap = mat('F6EEDF', MATTE), CREAM
    for x0, y0, x1, y1 in walls:
        along = y0 == y1
        a, b = (x0, x1) if along else (y0, y1)
        c = y0 if along else x0
        limit = W if along else D
        def held(p):       # 다른 벽이나 바깥벽에 닿는 끝인지
            if p <= .01 or p >= limit-.01: return True
            for q in walls:
                if q == [x0, y0, x1, y1]: continue
                if (q[1] == q[3]) != along:
                    qc, qa, qb = (q[0], q[1], q[3]) if along else (q[1], q[0], q[2])
                    if abs(qc-p) < .01 and qa-.01 <= c <= qb+.01: return True
            return False
        a0, b0 = a-(.18 if held(a) and a > .01 else 0), b+(.18 if held(b) and b < limit-.01 else 0)
        z = LOW+(.004 if along else 0)
        n = .2 if along else .197
        if along: cube(a0, c-n+.02, 0, b0, c+n-.02, z, body); box(b0-a0, 2*n, .1, cap, .04, .03, x=(a0+b0)/2, y=c, z=z)
        else: cube(c-n+.02, a0, 0, c+n-.02, b0, z, body); box(2*n, b0-a0, .1, cap, .04, .03, x=c, y=(a0+b0)/2, z=z)
        for p in (a, b):
            if held(p): continue
            if along: box(.2, .5, z+.14, WOOD, .05, .03, x=p, y=c)
            else: box(.5, .2, z+.14, WOOD, .05, .03, x=c, y=p)


def house(home):
    W, D = home['w'], home['d']
    K._stack.append(Matrix.Translation((-W/2, -D/2, 0)))
    base, out, curb = mat('B9B0A2', MATTE), mat('F3E9D6', MATTE), CREAM
    pool = home.get('pool')
    cube(-T, -T, -1.1, W+T, D+T, -.72, base)
    if pool:
        x0, y0, x1, y1 = pool
        for r in ((-T, -T, W+T, y0), (-T, y1, W+T, D+T), (-T, y0, x0, y1), (x1, y0, W+T, y1)): cube(r[0], r[1], -.72, r[2], r[3], -.02, out)
        quads([((x0+x1)/2, (y0+y1)/2, x1-x0, y1-y0)], WATER, -.3)
        for i, (px, py) in enumerate(((.25, .3), (.6, .62), (.75, .25), (.4, .75))):
            tube(flow([(x0+(x1-x0)*px-1, y0+(y1-y0)*py, -.29), (x0+(x1-x0)*px, y0+(y1-y0)*py+.25, -.29), (x0+(x1-x0)*px+1, y0+(y1-y0)*py, -.29)]), .05, WHITE, 4)
        for x, y, w, d in (((x0+x1)/2, y0, x1-x0+.6, .6), ((x0+x1)/2, y1, x1-x0+.6, .6), (x0, (y0+y1)/2, .6, y1-y0+.6), (x1, (y0+y1)/2, .6, y1-y0+.6)): box(w, d, .36, WHITE, .12, .06, x=x, y=y, z=-.24)
        for s in (0, 1): tube(flow([(x0+.5, y1-1.2-s*.9, -.3), (x0+.5, y1-1.2-s*.9, .7), (x0-.1, y1-1.2-s*.9, .95), (x0-.6, y1-1.2-s*.9, .6), (x0-.6, y1-1.2-s*.9, .02)]), .07, STEEL, 8)
    else: cube(-T, -T, -.72, W+T, D+T, -.02, out)
    zones = home['rooms']
    # 바닥: 방마다 정한 무늬, 나머지는 기본 무늬를 겹치지 않게 잘라 깐다
    xs = sorted({0, W}|{v for r in zones for v in (r[0], r[2])}|({pool[0], pool[2]} if pool else set()))
    ys = sorted({0, D}|{v for r in zones for v in (r[1], r[3])}|({pool[1], pool[3]} if pool else set()))
    def kind(x, y):
        if pool and pool[0] < x < pool[2] and pool[1] < y < pool[3]: return None
        return next((r[4] for r in zones if r[0] < x < r[2] and r[1] < y < r[3]), home['floor'])
    grid = {(i, j): kind((xs[i]+xs[i+1])/2, (ys[j]+ys[j+1])/2) for i in range(len(xs)-1) for j in range(len(ys)-1)}
    while grid:
        (i, j), k = min(grid.items())
        i1 = i
        while grid.get((i1+1, j)) == k and (i1+1, j) in grid: i1 += 1
        j1 = j
        while all((p, j1+1) in grid and grid[p, j1+1] == k for p in range(i, i1+1)): j1 += 1
        for p in range(i, i1+1):
            for q in range(j, j1+1): del grid[p, q]
        if k: paving(xs[i], ys[j], xs[i1+1], ys[j1+1], k, 0 if k != 'foyer' else -.008)
    with piece(1):
        with at(0, D): tall(home, 'back', W)
    with piece(2):
        with at(0, 0, 0, 90): tall(home, 'left', D)       # x 가 뒤로, 안쪽 면이 +x
    inside(home)
    # 앞쪽 턱
    gate, rail = home['gate'], home.get('rail')
    def ledge(x0, y0, x1, y1): box(x1-x0, y1-y0, CURB+.04, curb, .1, .05, x=(x0+x1)/2, y=(y0+y1)/2, z=-.02)
    if rail:
        for i in range(int((rail[1]-rail[0])/5)+1): box(.18, .18, 1.5, STEEL, .05, .03, x=rail[0]+i*5-(.0 if i else -.1), y=-.25)
        tube([(rail[0]-.2, -.25, 1.52), (rail[1]+.1, -.25, 1.52)], .1, STEEL, 8)
        ledge(rail[1], -T, W+T, 0)
    else: ledge(-T, -T, W+T, 0)
    if gate:
        ledge(W, 0, W+T, gate[0])
        ledge(W, gate[1], W+T, D+T)
        for y in gate: box(T+.14, .26, 1.5, WOOD if not home.get('rich') else GOLD, .06, .04, x=W+T/2, y=y)
        quads([(W+T/2, (gate[0]+gate[1])/2, T, gate[1]-gate[0]-.2)], mat('CFC6B8'), 0)
        box(1.1, gate[1]-gate[0]-.7, .06, mat('8C6A55', MATTE), .1, .02, x=W-.75, y=(gate[0]+gate[1])/2, z=.01)
    else: ledge(W, 0, W+T, D+T)
    K._stack.pop()


for n, home in enumerate(HOMES):
    def make(home=home): house(home)
    make.__name__ = 'house_'+home['id']
    item(limit=60000)(make)
run()
