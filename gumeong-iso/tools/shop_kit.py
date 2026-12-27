"""백화점 매장 공용 부품. 매장마다 이 부품으로 만들어야 화풍이 같다.

쓰는 법 (tools/build_shop_<이름>.py):
    import sys; from pathlib import Path; sys.path.insert(0, str(Path(__file__).parent))
    from shop_kit import *
    with at(*COUNTER): ...
    finish('파일이름')
실행: blender -b -P tools/build_shop_<이름>.py [-- render]   → .godot/shop_<이름>_iso.png, _staff.png

좌표: x 오른쪽, y 뒤쪽, z 위. 화면에서는 오른쪽 앞(+x, -y)에서 내려다본다. 단위는 게임과 같다(한 칸 3.086).
매장은 깊이 4칸 × 폭 3칸(대표님 2026-12-23). 파일에는 3×3칸(x, y 모두 -4.5~4.5) 기준으로 적고, 만들 때 앞(+x)으로 한 칸(WIDE) 늘어난다.
물건은 tools/shop_wide.py(손으로 정한 자리)나 tools/shop_wide_auto/<매장>.json(tools/shop_spread.js 가 길 1.8 이 나오게 찾은 자리)대로 옮겨진다.
길은 +x 쪽이고 손님은 거기서 들어온다. 계산대 앞면은 늘 진열장을 본다. 매장마다 배치가 달라야 한다:
벽면형(왼쪽 계산대, 뒤와 맞은편 진열) / 골목형(양옆 y+-3.4 긴 선반, 가운데로 걸어 들어가 맨 안쪽 계산대)
섬형(가운데 큰 진열대, 계산대는 뒤쪽) / 둘레형(둥근 계산대가 가운데, 진열이 둘레) / 무대형(최고급: 대표 상품 무대, 소파, 짧은 계산대)
계산대는 with counter(x, y, turn, length): 안에서 만든다. 걸어 다닐 틈은 1.3 이상.
직원 뒤는 꼬리 자리다: 다람쥐 1.7, 수달·여우 1.35, 나머지 1.0. tools/test_dept_tails.gd 가 벽을 뚫는지 검사한다.
가방의 앞면은 -y. 진열대는 양쪽에서 가방이 보이게 뒤판을 두지 않는다(뒤쪽 줄 y 3 이상만 뒤판 가능).
"""
import bpy, bmesh, json, sys
from math import sin, cos, pi, radians, sqrt, atan2
from pathlib import Path
from contextlib import contextmanager
from mathutils import Vector, Matrix
from mathutils.geometry import tessellate_polygon

root = Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# 자리 (x, y, z)
COUNTER = (-2.25, -.6, 0)      # 계산대 가운데. 앞면 +x, 길이는 y 방향
STAFF = (-3.56, .15, 0)        # 직원이 서는 곳
SIGN = (-3.45, 3.55, 0)        # 간판
BACK_A = (.45, 3.7, 0)         # 뒤쪽 큰 진열장 둘
BACK_B = (3.15, 3.7, 0)
ISLAND = (3.45, .05, 0)        # 계산대 맞은편 낮은 진열대 (길이는 y 방향)
SPIN = (3.4, -2.95, 0)         # 앞쪽 모서리 작은 진열대
COUNTER_L, COUNTER_D, COUNTER_H = 4.9, 1.35, 1.72

# 광택 네 가지만 쓴다
MATTE, SATIN, GLOSS, METAL = (.68, 0), (.45, 0), (.24, 0), (.3, .45)
LIT = (.5, 0, 1)      # 불이 들어온 것 (간판 뒤 불빛, 전등). 색은 밝은 전구색 FFE7AE 를 쓴다
_mats, _order = {}, []
bm = bmesh.new()
_item = bm.faces.layers.int.new('item')      # 몇 번째로 놓은 물건인지
_part = bm.faces.layers.int.new('part')      # 0 몸통, 1 뒷벽, 2 세우는 간판, 3 대표 상품, 4 왼쪽 벽(상영관)
_stack = [Matrix.Identity(4)]
_sign_at = None
_sign_spot = SIGN
_sign_mid = None      # 세우는 간판을 만들었으면 그 가운데 높이
_sign_look = None
_sign_back = None
GATE_X, GATE_H, SIGN_SIZE = 4.38, 4.7, 1.35      # 입구 간판 자리와 크기
_staff_at = None
_half = (4.55, 4.55)                 # 매장 반쪽 크기. 큰 매장은 big() 이 바꾼다
_gate = Matrix.Translation((21.6/7, 0, 0))           # 입구 간판을 옮기는 값
_lamps = []
# 매장은 앞(+x)으로 한 칸 넓다. 옮길 자리는 shop_wide.py, shop_wide_auto/<매장>.json. -- trace 는 넓히기 전 물건 모양만 적는다(shop_spread.js 용)
sys.path.insert(0, str(Path(__file__).parent))
from shop_wide import MOVES
_script = Path(sys.argv[sys.argv.index('-P')+1]).stem
_trace = 'trace' in sys.argv
WIDE = 21.6/7 if _script.startswith('build_shop_') and not _trace else 0
_auto_file = Path(__file__).parent/'shop_wide_auto'/(_script[11:]+'.json')
_auto = json.loads(_auto_file.read_text(encoding='utf8')) if WIDE and _auto_file.exists() else {}
_moves = dict(MOVES.get(_script[11:], {})) if WIDE else {}
_moved = set()
_count, _now_piece, _placing = 0, 0, True


@contextmanager
def _place():
    """맨 바깥에서 놓는 물건 하나. 번호를 매기고 정한 만큼 옮긴다"""
    global _count
    _count += 1
    n, start = _count, len(bm.faces)
    dx, dy = _auto.get(str(n), (0, 0))
    _stack.append(Matrix.Translation((dx, dy, 0)))
    try:
        yield
    finally:
        _stack.pop()
        if _trace and len(bm.faces) != start:
            for f in bm.faces:
                if f[_item] == 0: f[_item] = n


def _loose():
    return _placing and len(_stack) == 1 and _now_piece != 2


def _placed(make):
    def call(*a, **k):
        if not _loose(): return make(*a, **k)
        with _place(): return make(*a, **k)
    return call
_hero_spot = None
_use_zone = True
LOWER = .65      # 계산대를 동물 키에 맞게 낮추는 값 (윗면 1.72 → 1.07)


def _bsdf(m):
    return next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')


def mat(color, finish=SATIN):
    key = (color.upper(), finish)
    if key not in _mats:
        m = bpy.data.materials.new('%s_%d_%d%s' % (key[0], finish[0]*100, finish[1]*100, '_lit' if len(finish) > 2 else ''))
        m.use_nodes = True
        m.use_backface_culling = True      # 오른쪽 줄에서 좌우로 뒤집어도 밝기가 그대로이도록
        s = _bsdf(m)
        s.inputs['Base Color'].default_value = [((v/255+.055)/1.055)**2.4 if v > 10 else v/255/12.92 for v in bytes.fromhex(key[0])]+[1]
        s.inputs['Roughness'].default_value, s.inputs['Metallic'].default_value = finish[:2]
        if len(finish) > 2:
            s.inputs['Emission Color'].default_value = s.inputs['Base Color'].default_value
            s.inputs['Emission Strength'].default_value = 1.0
        _mats[key] = len(_order)
        _order.append(m)
    return _mats[key]


@contextmanager
def piece(number):
    """이 안에서 만든 것을 따로 떼어 낸다. 세우는 간판에 장식을 더할 때는 with piece(2): 안에서 만든다"""
    global _now_piece
    old, _now_piece = _now_piece, number
    start = len(bm.faces)
    yield
    _now_piece = old
    bm.faces.ensure_lookup_table()
    for f in bm.faces[start:]: f[_part] = number


@contextmanager
def hero():
    """대표 상품 (매장에 하나). 원점은 지금 자리의 가운데. 오른쪽 줄에서도 앞면이 화면을 보게 게임에서 다시 뒤집는다"""
    global _hero_spot
    p = _stack[-1].translation
    _hero_spot = (p.x, p.y, 0)
    with piece(3): yield


@contextmanager
def at(x=0, y=0, z=0, turn=0, size=1, tilt=0, lean=0):
    """turn: 위에서 본 회전(도), tilt: 앞뒤 기울기, lean: 옆 기울기"""
    if len(_stack) == 1 and (round(x, 2), round(y, 2)) in _moves:
        key = (round(x, 2), round(y, 2))
        _moved.add(key)
        x, y, *spin = _moves[key]
        if spin: turn = spin[0]
    elif _loose():
        with _place(), at(x, y, z, turn, size, tilt, lean): yield
        return
    _stack.append(_stack[-1] @ Matrix.Translation((x, y, z)) @ Matrix.Rotation(radians(turn), 4, 'Z')
                  @ Matrix.Rotation(radians(tilt), 4, 'X') @ Matrix.Rotation(radians(lean), 4, 'Y') @ Matrix.Scale(size, 4))
    try:
        yield
    finally:
        _stack.pop()


def skin(rows, color, caps=True, closed=False):
    """점 고리들을 이어 붙인다. 고리는 점 개수가 같아야 한다."""
    m = _stack[-1]
    rows = [[bm.verts.new(m @ Vector(p)) for p in row] for row in rows]
    n, made = len(rows[0]), []
    pairs = list(zip(rows, rows[1:]))+([(rows[-1], rows[0])] if closed else [])
    for a, b in pairs:
        for i in range(n):
            made.append(bm.faces.new((a[i-1], a[i], b[i], b[i-1])))
    if caps and not closed:
        made += [bm.faces.new(rows[0]), bm.faces.new(rows[-1])]
    for f in made:
        f.material_index, f.smooth = color, True
    bmesh.ops.recalc_face_normals(bm, faces=made)


def rr(w, d, r, seg=3, x=0, y=0):
    """둥근 네모 고리 (위에서 본 모양)"""
    r = min(r, w/2-.001, d/2-.001)
    return [(x+sx*(w/2-r)+r*cos(a), y+sy*(d/2-r)+r*sin(a)) for k, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1)))
            for a in (pi/2*(k+i/seg) for i in range(seg+1))]


def loft(rows, color, seg=3):
    """rows: (높이, 가로, 세로, 모서리 둥글기[, x, y]) — 가방 몸통처럼 부드럽게 변하는 모양"""
    skin([[(px, py, r[0]) for px, py in rr(r[1], r[2], r[3], seg, *(r[4:6] or (0, 0)))] for r in rows], color)


def box(w, d, h, color, r=.08, e=.04, x=0, y=0, z=0, seg=3):
    """모서리가 둥근 상자. x, y는 가운데, z는 밑면"""
    e = min(e, h/2.1, w/2.1, d/2.1)
    k = e*.3
    loft([(z, w-2*e, d-2*e, r-e, x, y), (z+k, w-2*k, d-2*k, r-k, x, y), (z+e, w, d, r, x, y),
          (z+h-e, w, d, r, x, y), (z+h-k, w-2*k, d-2*k, r-k, x, y), (z+h, w-2*e, d-2*e, r-e, x, y)], color, seg)


def lathe(profile, color, seg=20, x=0, y=0):
    """profile: (반지름, 높이) 목록을 빙 돌린다"""
    skin([[(x+max(r, .002)*cos(2*pi*i/seg), y+max(r, .002)*sin(2*pi*i/seg), z) for i in range(seg)] for r, z in profile], color)


def disc(r, h, color, x=0, y=0, z=0, e=.035, seg=24):
    """모서리가 둥근 원판·기둥"""
    e = min(e, h/2.1, r*.8)
    lathe([(r-e, z), (r-e*.3, z+e*.3), (r, z+e), (r, z+h-e), (r-e*.3, z+h-e*.3), (r-e, z+h)], color, seg, x, y)


def ball(r, color, x=0, y=0, z=0, seg=12, flat=1):
    lathe([(r*sin(pi*i/(seg//2)), z-r*flat*cos(pi*i/(seg//2))) for i in range(seg//2+1)], color, seg, x, y)


def tube(points, r, color, seg=8, closed=False):
    """점을 따라가는 둥근 막대. r은 숫자 하나 또는 점마다 하나"""
    p = [Vector(q) for q in points]
    n = len(p)
    rows, side = [], None
    for i in range(n):
        a = p[i-1] if i or closed else p[i]
        b = p[(i+1) % n] if i < n-1 or closed else p[i]
        t = (b-a).normalized()
        if side is None:
            side = t.cross(Vector((0, 0, 1)) if abs(t.z) < .9 else Vector((0, 1, 0))).normalized()
        else:
            side = (side-t*side.dot(t)).normalized()
        up, q = t.cross(side), r[i] if isinstance(r, (list, tuple)) else r
        rows.append([p[i]+q*(cos(2*pi*k/seg)*side+sin(2*pi*k/seg)*up) for k in range(seg)])
    skin(rows, color, closed=closed)


def arc(w, h, n=9, y=0, z=0, power=1):
    """가방 손잡이처럼 솟은 반원 점들"""
    return [(-w/2*cos(pi*i/(n-1)), y, z+h*sin(pi*i/(n-1))**power) for i in range(n)]


def frame(w, h, r, color, corner=.08, y=0, z=0, x=0):
    """앞면(-y)에 붙이는 네모 테두리. 가운데가 (x, z)"""
    tube([(x+a, y, z+b) for a, b in rr(w, h, corner, 2)], r, color, 6, True)


def smooth(points, n=6):
    """닫힌 굵은 점들을 부드러운 곡선으로"""
    out, k = [], len(points)
    for i in range(k):
        a, b, c, d = (Vector(points[(i+j) % k]) for j in (-1, 0, 1, 2))
        for s in range(n):
            t = s/n
            out.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return [tuple(v) for v in out]


def flow(points, n=4):
    """열린 점들을 부드러운 곡선으로"""
    p = [Vector(points[0])]+[Vector(q) for q in points]+[Vector(points[-1])]
    out = []
    for i in range(1, len(p)-2):
        a, b, c, d = p[i-1:i+3]
        for s in range(n):
            t = s/n
            out.append(.5*((2*b)+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3))
    return [tuple(v) for v in out]+[tuple(p[-1])]


def _inset(p, k):
    out, n = [], len(p)
    area = sum(p[i-1][0]*p[i][1]-p[i][0]*p[i-1][1] for i in range(n))
    for i in range(n):
        a, b = Vector(p[i-1][:2]), Vector(p[(i+1) % n][:2])
        t = (b-a).normalized()*(1 if area > 0 else -1)
        out.append((p[i][0]-t.y*k, p[i][1]+t.x*k))
    return out


def slab(outline, thick, color, e=.03, y=0):
    """(가로, 높이) 윤곽을 앞뒤로 두께만큼 세운 판. 앞면은 -y. 윤곽 점은 너무 촘촘한 모서리를 피한다"""
    e = min(e, thick/2.1)
    rows = [(y-thick/2, e), (y-thick/2+e*.3, e*.3), (y-thick/2+e, 0), (y+thick/2-e, 0), (y+thick/2-e*.3, e*.3), (y+thick/2, e)]
    rings = [[(a, v, b) for a, b in _inset(outline, k)] for v, k in rows]
    skin(rings, color, False)
    m = _stack[-1]          # 고양이 귀처럼 움푹한 윤곽도 바르게 메운다
    for ring, front in ((rings[0], True), (rings[-1], False)):
        v = [bm.verts.new(m @ Vector(p)) for p in ring]
        want = m.to_3x3() @ Vector((0, -1 if front else 1, 0))
        for t in tessellate_polygon([[Vector((p[0], p[2], 0)) for p in ring]]):
            face = bm.faces.new([v[i] for i in t])
            face.normal_update()
            if face.normal.dot(want) < 0: face.normal_flip()
            face.material_index, face.smooth = color, True


# ---------------- 매장마다 같은 모양으로 쓰는 것 ----------------
def register(body, screen='A9E0EE'):
    """계산 화면. 화면은 -x(직원 쪽)를 본다. 계산대 윗면에 놓는다"""
    b = mat(body)
    box(.86, .95, .2, b, .1, .05)
    box(.3, .34, .3, b, .08, .04, z=.16, x=.08)
    with at(.0, 0, .36, turn=90, tilt=26):   # 윗부분이 직원 반대쪽(+x)으로 눕고 화면은 직원 얼굴을 올려다본다
        with at(turn=180):
            box(1.0, .12, .68, b, .05, .04)
            box(.86, .03, .54, mat(screen, SATIN), .03, .012, y=-.06, z=.07)
            for i in range(3):          # 켜진 화면: 물건 목록 줄과 계산 단추 (글씨 없음)
                box(.42, .02, .07, mat('FFFFFF'), .02, .006, x=-.15, y=-.08, z=.46-.13*i)
            box(.2, .02, .33, mat('FFFFFF'), .03, .006, x=.26, y=-.08, z=.2)
            box(.2, .02, .08, mat('6CC48A'), .02, .006, x=.26, y=-.08, z=.105)


def reader(body, screen=None):
    """계산대 위 탁상 거울 (대표님: 옆에 작은 건 거울). +x(손님 쪽)를 보고 윗부분이 뒤로 눕는다"""
    b = mat(body)
    box(.3, .46, .07, b, .06, .03)
    with at(0, 0, .05, turn=90, tilt=-16):
        box(.58, .08, .66, b, .1, .03)
        box(.46, .03, .54, mat('DCECF3', GLOSS), .07, .012, y=-.04, z=.06)
        for x, k in ((-.07, .2), (.05, .12)):     # 비스듬한 반짝임
            tube([(x-k/2, -.056, .33-k*.6), (x+k/2, -.056, .33+k*.6)], .016, mat('FFFFFF'), 5)


skin, loft, box, lathe, disc, ball, tube, frame, slab = map(_placed, (skin, loft, box, lathe, disc, ball, tube, frame, slab))


def sign(outline, rim, plate, post, base=None, thick=.16, height=1.65, plate_inset=.13, spot=SIGN):
    """입구 위에 걸리는 빈 간판. outline은 가운데 (0,0) 기준 (가로, 높이). 이름은 게임에서 앞뒤로 얹는다.
    만들 때는 기둥 간판 자리(spot, turn=45, 가운데 높이 height-low)에 놓고, finish 가 _hang_sign 으로 입구 위에 옮긴다.
    장식을 더할 때도 그 자리에 with piece(2), at(*spot, turn=45): 로 만들면 함께 옮겨진다"""
    global _sign_at, _sign_spot, _sign_mid, _sign_look
    _sign_spot = spot
    low = min(p[1] for p in outline)
    with piece(2), at(*spot, turn=45):
        _sign_mid, _sign_look = height-low, (rim, post, thick)
        with at(0, 0, height-low):
            slab(outline, thick, rim, .05)
            slab(_inset(outline, plate_inset), thick+.03, plate, .015)
            _sign_at = _stack[-1] @ Matrix.Translation((0, -(thick+.03)/2-.005, 0))


@contextmanager
def lowered():
    """이 안에서 만든 계산대를 동물 키에 맞게 낮춘다 (높이는 COUNTER_H 로 만들면 된다)"""
    global _use_zone
    _use_zone = False
    start = len(bm.verts)
    yield
    bm.verts.ensure_lookup_table()
    for v in bm.verts[start:]:
        v.co.z = v.co.z*(1.48-LOWER)/1.48 if v.co.z < 1.48 else v.co.z-LOWER


def staff(x, y, turn=0):
    """직원이 서는 곳. turn 0 이면 +x 를 본다"""
    global _staff_at
    _staff_at = _stack[-1] @ Matrix.Translation((x, y, 0)) @ Matrix.Rotation(radians(turn), 4, 'Z')


@contextmanager
def counter(x, y, turn=0, length=COUNTER_L):
    """계산대를 원하는 곳에 놓는다. 앞면은 +x 를 turn 만큼 돌린 쪽(turn=-90 이면 -y). 직원은 저절로 그 뒤에 선다"""
    with lowered(), at(x, y, 0, turn=turn):
        staff(-1.36, length/2-1.7)
        yield


def counter_top(color, over=.09, thick=.17, r=.2, ret=True, length=COUNTER_L):
    """ㄱ자 계산대 윗판. 계산대 자리(at(*COUNTER)) 안에서 부른다"""
    box(COUNTER_D+2*over, length+2*over, thick, color, r, .06, z=COUNTER_H-thick, seg=5)
    if ret:
        box(1.55, 1.05+over, thick, color, min(r, .3), .06, x=-1.32, y=length/2-.5, z=COUNTER_H-thick-.004, seg=5)


# ---------------- 최고급 무대형에 쓰는 것 ----------------
def stage(r, body, trim, top, lit=True):
    """대표 상품을 올리는 둥근 두 단 무대. 단 밑에서 불빛이 샌다. 윗면 높이를 돌려준다"""
    for k, z in ((1, 0), (.7, .36)):
        disc(r*k-.09, .1, mat('FFE7AE', LIT) if lit else trim, z=z, e=.02, seg=36)
        disc(r*k, .24, body, z=z+.08, e=.05, seg=36)
        disc(r*k+.025, .07, trim, z=z+.2, e=.025, seg=36)
        disc(r*k-.07, .05, top, z=z+.31, e=.015, seg=36)
    return .72


def sofa(w, fabric, legs, cushion=None):
    """손님용 소파. 앞면 -y, 깊이 1.35"""
    for sx in (-1, 1):
        for sy in (-1, 1): disc(.08, .2, legs, sx*(w/2-.2), sy*.45, seg=10)
    box(w, 1.25, .34, fabric, .22, .08, z=.16, seg=5)
    n = max(1, round(w/1.2))
    k = (w-.5)/n
    for i in range(n): box(k-.04, .95, .26, fabric if cushion is None else cushion, .16, .1, x=-(w-.5)/2+k*(i+.5), y=-.1, z=.46, seg=4)
    box(w-.1, .34, 1.15, fabric, .16, .14, y=.48, z=.3, seg=5)
    for s in (-1, 1): box(.34, 1.2, .72, fabric, .16, .14, x=s*(w/2-.17), y=-.02, z=.28, seg=5)


def tea_table(r, h, top, leg):
    """작고 둥근 탁자. 윗면 높이를 돌려준다"""
    disc(r*.55, .08, leg, seg=18)
    disc(.07, h-.1, leg, z=.05, seg=10)
    disc(r, .1, top, z=h-.1, seg=24)
    return h


# ---------------- 가방 (밑면 가운데가 원점, 앞면 -y) ----------------
def clasp(color, y, z, r=.05):
    ball(r, color, 0, y, z, 8, .8)


def chain(points, color, r=.034):
    """구슬 사슬 끈. 점마다 구슬을 하나씩"""
    for p in points:
        ball(r, color, *p, seg=6)


def tote(w, d, h, body, trim, metal, handle=None, flare=.86):
    """손잡이 달린 손가방. 위가 살짝 좁다"""
    handle = trim if handle is None else handle
    loft([(0, w-.1, d-.1, .06), (.05, w, d, .1), (h*.55, w*.96, d*.86, .1), (h*.95, w*flare, d*.56, .08), (h, w*flare-.08, d*.4, .05)], body)
    box(w*.99+.02, d+.02, h*.14, trim, .1, .03, z=.015)
    for s in (-1, 1):
        tube(arc(w*.5, h*.52, 9, s*d*.2, h*.9), .034, handle, 6)
    box(w*.2, .05, h*.3, trim, .02, .015, y=-d*.36, z=h*.6)
    clasp(metal, -d*.4, h*.67)


def flap(w, d, h, body, metal, cover=None, strap='chain', quilt=False):
    """덮개 가방. strap: chain(구슬 사슬), loop(손잡이), none"""
    cover = body if cover is None else cover
    loft([(0, w-.1, d-.08, .06), (.05, w, d, .1), (h*.8, w*.98, d*.92, .1), (h*.96, w*.93, d*.7, .1), (h, w*.86, d*.5, .08)], body)
    out = [(-w*.47, h*.9), (-w*.47, h*.52), (-w*.36, h*.4), (w*.36, h*.4), (w*.47, h*.52), (w*.47, h*.9), (w*.36, h*.97), (-w*.36, h*.97)]
    slab(out, .09, cover, .035, -d*.47)
    if quilt:
        for s in (-1.5, -.5, .5, 1.5):   # 세로 결 (그물 누빔은 실제 상표를 떠올려서 쓰지 않는다)
            tube([(s*w*.22, -d*.47-.046, h*.9), (s*w*.22, -d*.47-.046, h*.47)], .02, cover, 6)
    clasp(metal, -d*.47-.05, h*.5, .055)
    if strap == 'chain':
        chain(arc(w*.8, h*.85, 15, 0, h*.86), metal)
    elif strap == 'loop':
        tube(arc(w*.45, h*.42, 9, 0, h*.93), .036, cover, 6)


def pouch(s, body, cord, handle=True):
    """끈으로 조인 말랑한 주머니 가방. s는 폭"""
    lathe([(s*.3, 0), (s*.44, s*.05), (s*.5, s*.28), (s*.44, s*.52), (s*.24, s*.74), (s*.2, s*.8), (s*.27, s*.92), (s*.31, s*1.0), (s*.2, s*.96), (.01, s*.92)], body, 14)
    lathe([(s*.215, s*.74), (s*.265, s*.77), (s*.215, s*.81)], cord, 12)
    for k in (-1, 1):
        ball(s*.075, cord, k*s*.09, -s*.27, s*.76, 8)
    if handle:
        tube(arc(s*.5, s*.42, 9, 0, s*.8), .03, cord, 6)


def duffel(w, r, body, trim, metal):
    """둥근 여행 손가방. 눕힌 통 모양"""
    with at(0, 0, r, lean=90):
        with at(0, 0, -w/2):
            lathe([(r*.6, 0), (r*.88, .04), (r, .13), (r, w-.13), (r*.88, w-.04), (r*.6, w)], body, 18)
            for z in (w*.24, w*.7):
                lathe([(r*.98, z), (r+.025, z+.015), (r+.025, z+.075), (r*.98, z+.09)], trim, 18)
    for s in (-1, 1):
        tube(arc(w*.5, r*.72, 9, s*r*.36, r*1.86), .038, trim, 6)
    box(w*.2, .05, r*.3, trim, .02, .015, y=-r*.98, z=r*.85)
    clasp(metal, -r*1.02, r)


def suitcase(w, d, h, body, trim, metal, pull=True):
    """세워 두는 바퀴 가방"""
    for sx in (-1, 1):
        for sy in (-1, 1):
            ball(.07, mat('3A3532'), sx*(w/2-.13), sy*(d/2-.1), .07, 8)
    box(w, d, h, body, .13, .07, z=.09)
    for s in (-.27, .27):
        box(.07, d+.03, h-.05, trim, .03, .02, x=s*w, z=.115)
    tube(arc(w*.36, .13, 7, 0, h+.08), .035, trim, 6)
    if pull:
        for s in (-1, 1):
            tube([(s*w*.2, d*.3, h), (s*w*.2, d*.3, h+.52)], .022, metal, 6)
        box(w*.55, .09, .09, trim, .04, .03, y=d*.3, z=h+.49)


# ---------------- 등급별 바닥과 벽 ----------------
# 보통: 없음 / 고급: floor() / 최고급: floor() + back_wall() + wall_sign() (세우는 간판 sign()은 쓰지 않는다)
# finish('이름', floor=lambda: floor(...), wall=lambda: (back_wall(...), wall_sign(...)))
FLOOR_H = .05


def quads(rects, color, z):
    """바닥 무늬: (가운데 x, y, 가로, 세로) 납작한 판들"""
    m = _stack[-1]
    for x, y, w, d in rects:
        f = bm.faces.new([bm.verts.new(m @ Vector((x+a*w/2, y+b*d/2, z))) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
        f.material_index = color


def floor(edge, tiles, n=6, trim=None, margin=.42, gap=.035):
    """얇은 바닥. edge: 둘레 색, tiles: 번갈아 놓는 타일 색들, trim: 안쪽에 두르는 가는 금속 테(최고급)"""
    box(9.08+WIDE, 9.08, FLOOR_H, edge, .1, .02, x=WIDE/2)
    inner = 9.08-2*margin
    k = inner/n
    nx = round((inner+WIDE)/k)
    kx = (inner+WIDE)/nx
    for c in range(len(tiles)):
        quads([(-inner/2+kx*(i+.5), -inner/2+k*(j+.5), kx-gap, k-gap) for i in range(nx) for j in range(n) if (i+j) % len(tiles) == c], tiles[c], FLOOR_H+.012)
    if trim is not None:
        e = inner/2+margin*.42
        quads([(WIDE/2, s*e, 2*e+.09+WIDE, .09) for s in (-1, 1)]+[(s*e+(WIDE if s > 0 else 0), 0, .09, 2*e-.09) for s in (-1, 1)], trim, FLOOR_H+.012)


WALL_H, WALL_Y = 4.5, 4.4      # 벽은 뒤쪽 한 면만


def back_wall(color, trim, panel, top=None, lamps=(.45, 3.15)):
    """최고급 뒷벽. top: 가운데가 솟은 윗선 (가로, 높이) 점들. lamps: 진열장 위 전등 자리"""
    w = 8.86
    e = w/2+WIDE         # 오른쪽 끝
    crown = [(e if x > 4.4 else max(-w/2, x), z) for x, z in top] if top else [(e, WALL_H), (-w/2, WALL_H)]
    with at(0, WALL_Y, 0):
        slab([(-w/2, FLOOR_H), (e, FLOOR_H)]+crown, .2, color, .04)
        box(w+.06+WIDE, .3, .34, trim, .06, .04, x=WIDE/2, y=-.02, z=FLOOR_H)
        tube([(x, 0, z+.02) for x, z in crown], .1, trim, 8)
        for x, z in (crown[0], crown[-1]): ball(.11, trim, x, 0, z+.02, 10)
        for x, pw in ((-2.35, 4.0), (.45, 1.3), (1.85, 1.1), (3.2, 1.2))+(((4.6, 1.2), (6.3, 1.8)) if WIDE else ()):
            box(pw, .06, 1.7 if x < 0 else 3.5, panel, .08, .02, x=x, y=-.1, z=.6)
            frame(pw-.12, (1.7 if x < 0 else 3.5)-.12, .025, trim, .08, y=-.14, z=.6+(.85 if x < 0 else 1.75), x=x)
        for x in tuple(lamps)+((6.3,) if WIDE else ()):
            _lamps.append(_stack[-1] @ Matrix.Translation((x, -.12, 2.75)))
            tube(flow([(x, -.08, 4.05), (x, -.3, 4.3), (x, -.62, 4.22)]), .035, trim, 6)
            with at(x, -.64, 3.98):
                lathe([(.05, .25), (.1, .24), (.2, .04), (.17, .04), (.05, .2)], trim, 14)
                ball(.12, mat('FFE7AE', LIT), 0, 0, .05, 10)


def wall_sign(outline, rim, plate, size=1.7, x=-2.35, z=3.3):
    """벽에 거는 큰 간판. 뒤에서 불빛이 새어 나온다. outline 은 sign() 과 같은 크기 기준"""
    global _sign_at
    with at(x, WALL_Y-.2, z, size=size):
        slab(_inset(outline, -.075), .05, mat('FFE7AE', LIT), .02, .04)
        slab(outline, .13, rim, .045, -.05)
        slab(_inset(outline, .11), .15, plate, .015, -.055)
        _sign_at = _stack[-1] @ Matrix.Translation((0, -.135, 0))


# ---------------- 큰 매장 (서점 13×9칸, 키즈카페 13×6칸) ----------------
def big(w, d, gate_x, gate_side):
    """맨 먼저 부른다. w, d: 매장 전체 크기, gate_x: 입구 간판 가운데, gate_side: -1 이면 앞(-y), 1 이면 뒤(+y)가 입구"""
    global _half, _gate, _use_zone, SIGN_SIZE, GATE_H, WIDE, _placing
    WIDE, _placing = 0, False
    SIGN_SIZE, GATE_H = 2.1, 5.2
    _half, _use_zone = (w/2, d/2), False
    _gate = Matrix.Translation((gate_x, gate_side*(d/2-.2), 0)) @ Matrix.Rotation(radians(90*gate_side), 4, 'Z') @ Matrix.Translation((-GATE_X, 0, 0))


def big_floor(edge, tiles, n, margin=.42, gap=.04):
    """큰 매장 바닥. n: 가로 타일 수"""
    w, d = 2*_half[0]-.02, 2*_half[1]-.02
    box(w, d, FLOOR_H, edge, .1, .02)
    a, b = w-2*margin, d-2*margin
    m = max(1, round(b/(a/n)))
    kx, ky = a/n, b/m
    for c in range(len(tiles)):
        quads([(-a/2+kx*(i+.5), -b/2+ky*(j+.5), kx-gap, ky-gap) for i in range(n) for j in range(m) if (i+j) % len(tiles) == c], tiles[c], FLOOR_H+.012)


# ---------------- 마무리 ----------------


def _lower_counter():
    """계산대 몸통만 눌러 낮춘다. 윗판과 그 위의 화면, 거울, 가방은 모양 그대로 내려온다"""
    for v in bm.verts:
        if v.co.x < -1.35 and v.co.y < 2.75:
            v.co.z = v.co.z*(1.48-LOWER)/1.48 if v.co.z < 1.48 else v.co.z-LOWER


def _hang_sign():
    """기둥 간판 자리에 만든 판과 장식을 입구 위로 옮기고, 받치는 기둥 둘과 가로대를 세운다"""
    global _sign_at, _sign_spot, _sign_back
    old = Matrix.Translation((_sign_spot[0], _sign_spot[1], _sign_mid)) @ Matrix.Rotation(radians(45), 4, 'Z')
    new = _gate @ Matrix.Translation((GATE_X, 0, GATE_H)) @ Matrix.Rotation(radians(90), 4, 'Z') @ Matrix.Scale(SIGN_SIZE, 4)
    move = new @ old.inverted()
    for v in {v for f in bm.faces if f[_part] == 2 for v in f.verts}: v.co = move @ v.co
    _sign_at = move @ _sign_at
    rim, post, thick = _sign_look
    _sign_back = new @ Matrix.Translation((0, (thick+.03)/2+.005, 0)) @ Matrix.Rotation(radians(180), 4, 'Z')
    _sign_spot = tuple(_gate @ Vector((GATE_X, 0, 0)))
    _stack.append(_gate)
    with piece(2):
        for s in (-1, 1):
            disc(.2, .12, rim, GATE_X-.04, s*4.3, e=.04, seg=16)
            disc(.1, GATE_H+.12, post, GATE_X-.04, s*4.3, z=.05, seg=12)
            ball(.15, rim, GATE_X-.04, s*4.3, GATE_H+.22, 12)
        box(.13, 8.6, .3, post, .06, .03, x=GATE_X-.02, z=GATE_H-.15)
    _stack.pop()


def finish(name, limit=32000, floor=None, wall=None):
    global _sign_at, _sign_back, _placing
    _placing = False
    if _trace:
        if _use_zone: _lower_counter()
        at_ = _staff_at if _staff_at else Matrix.Translation(STAFF)
        faces = [[f[_item]]+[round(c, 2) for v in f.verts for c in v.co] for f in bm.faces if f[_part] != 2]
        (root/('.godot/trace_%s.json' % name)).write_text(json.dumps({'staff': [at_[0][3], at_[1][3], at_[0][0], at_[1][0]], 'faces': faces}))
        print('CHECK trace', name, _count, sum(1 for f in faces if f[0] == 0), flush=True)
        return
    if WIDE:
        assert _moved == set(_moves), ('못 옮긴 것', set(_moves)-_moved)
        _moves.clear()
        limit += 2500
    if _use_zone: _lower_counter()
    if _sign_mid is not None: _hang_sign()
    if floor:
        for v in bm.verts: v.co.z += FLOOR_H
        if _sign_at: _sign_at = Matrix.Translation((0, 0, FLOOR_H)) @ _sign_at
        if _sign_back: _sign_back = Matrix.Translation((0, 0, FLOOR_H)) @ _sign_back
        floor()
    if wall:
        with piece(1): wall()
    low = [v.co for v in bm.verts if v.co.z < 3.2 or (v.co.x < 4+WIDE and _half[0] < 5)]      # 머리 위 간판 장식은 길 쪽으로 조금 나와도 된다
    lo, hi = [min(c[i] for c in low) for i in range(3)], [max(c[i] for c in low) for i in range(3)]
    if _sign_mid is not None: limit += 1200      # 입구 간판 몫
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=1e-5)
    bmesh.ops.triangulate(bm, faces=list(bm.faces))
    bmesh.ops.dissolve_degenerate(bm, dist=1e-5, edges=list(bm.edges))
    for e in bm.edges:
        e.smooth = len(e.link_faces) != 2 or e.calc_face_angle(0) < radians(50)
    tris, marks, board = len(bm.faces), [], None
    for part, keep in (('Shop', 0), ('Wall', 1), ('SignBoard', 2), ('Hero', 3), ('WallLeft', 4)):
        copy = bm.copy()
        layer = copy.faces.layers.int['part']
        bmesh.ops.delete(copy, geom=[f for f in copy.faces if f[layer] != keep], context='FACES')
        if copy.faces:
            mesh = bpy.data.meshes.new(name+part)
            copy.to_mesh(mesh)
            for m in _order: mesh.materials.append(m)
            obj = bpy.data.objects.new(part, mesh)
            if part == 'SignBoard':      # 원점을 간판 기둥에 둔다 (오른쪽 줄에서 간판만 다시 화면을 보게)
                mesh.transform(Matrix.Translation((-_sign_spot[0], -_sign_spot[1], 0)))
                obj.location = (_sign_spot[0], _sign_spot[1], 0)
                board = obj
            if part == 'Hero':
                mesh.transform(Matrix.Translation([-v for v in _hero_spot]))
                obj.location = _hero_spot
            scene.collection.objects.link(obj)
            w = obj.modifiers.new('n', 'WEIGHTED_NORMAL')
            w.keep_sharp, w.weight = True, 100
            marks.append(obj)
        copy.free()
    obj = marks[0]
    for label, spot in (('Sign', _sign_at), ('SignBack', _sign_back)):   # 게임에서 이름을 얹는 자리 (앞, 뒤)
        if not spot: continue
        e = bpy.data.objects.new(label, None)
        e.matrix_world = spot
        scene.collection.objects.link(e)
        if board:
            bpy.context.view_layer.update()
            e.parent, e.matrix_parent_inverse = board, board.matrix_world.inverted()
        marks.append(e)
    for i, m in enumerate(_lamps):               # 벽 전등 불빛이 번지는 자리
        e = bpy.data.objects.new('Lamp%d' % i, None)
        e.matrix_world = m
        scene.collection.objects.link(e)
        marks.append(e)
    e = bpy.data.objects.new('Staff', None)      # 직원이 서는 자리. +x 를 본다
    e.matrix_world = _staff_at if _staff_at else Matrix.Translation(STAFF)
    scene.collection.objects.link(e)
    marks.append(e)
    print('CHECK', name, 'tris', tris, 'mats', len(_order), 'lo', [round(v, 2) for v in lo], 'hi', [round(v, 2) for v in hi], flush=True)
    assert tris <= limit, '삼각형이 너무 많음'
    assert all(lo[i] >= -_half[i] and hi[i] <= _half[i]+(WIDE if i == 0 else 0) for i in (0, 1)) and lo[2] > -.01, '자리를 벗어남'
    for o in marks:
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(root/'shop3d/models/shops'/(name+'.glb')), use_selection=True, export_yup=True,
                              export_apply=True, export_texcoords=False, export_vertex_color='NONE')
    if 'render' in sys.argv:
        _render(name, obj)


def _render(name, obj):
    scene.render.engine = 'CYCLES'
    scene.cycles.samples, scene.cycles.use_denoising = 20, True
    scene.render.resolution_x, scene.render.resolution_y = 900, 760
    scene.view_settings.view_transform = 'Standard'
    world = scene.world = bpy.data.worlds.new('w')
    world.use_nodes = True
    next(n for n in world.node_tree.nodes if n.type == 'BACKGROUND').inputs[0].default_value = (.86, .89, .93, 1)
    next(n for n in world.node_tree.nodes if n.type == 'BACKGROUND').inputs[1].default_value = .75
    sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN'))
    sun.data.energy, sun.data.angle = 2.3, .15
    sun.rotation_euler = (radians(38), radians(20), radians(15))
    scene.collection.objects.link(sun)
    bpy.ops.mesh.primitive_plane_add(size=1)     # 확인용 바닥 (모델에는 없음)
    g = bpy.context.object
    g.scale = (2*_half[0]+.16+WIDE, 2*_half[1]+.16, 1)
    g.location.x = WIDE/2
    m = bpy.data.materials.new('g')
    m.use_nodes = True
    _bsdf(m).inputs['Base Color'].default_value = (.7, .7, .72, 1)
    g.data.materials.append(m)
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c'))
    scene.collection.objects.link(cam)
    scene.camera = cam
    for view, pos, look, scale in ((("iso"), (20, -20, 17), (0, 0, 1.7), 14.5), ('staff', (-13, -5, 9), (.6, 0, 1.2), 12)):
        if _half[0] > 5:      # 큰 매장: 전체와 정면 위
            pos, look, scale = ((60, -60, 49), (0, 0, 1), _half[0]*2.75) if view == 'iso' else ((0, -40, 60), (0, 0, 0), _half[0]*2.1)
        if WIDE: pos, look, scale = (pos[0]+WIDE/2, pos[1], pos[2]), (look[0]+WIDE/2, look[1], look[2]), scale*1.15
        cam.data.type, cam.data.ortho_scale = 'ORTHO', scale
        cam.location = pos
        cam.rotation_euler = (Vector(look)-Vector(pos)).to_track_quat('-Z', 'Y').to_euler()
        scene.render.filepath = str(root/('.godot/shop_%s_%s.png' % (name, view)))
        bpy.ops.render.render(write_still=True)
