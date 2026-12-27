"""집 가구 공용 틀. 백화점 매장과 같은 부품(shop_kit)을 써서 화풍을 맞춘다. 가구 하나가 모델 하나다(나중에 플레이어가 옮기고 돌린다).

쓰는 법 (tools/build_home_<묶음>.py):
    import sys; from pathlib import Path; sys.path.insert(0, str(Path(__file__).parent))
    from home_kit import *
    @item(limit=3000)
    def sofa2(): box(...); with at(...): ...
    run()
실행: blender -b -P tools/build_home_<묶음>.py [-- render] [-- 이름 이름]  → shop3d/models/homes/<이름>.glb, 그림은 .godot/home_<묶음>.png
좌표: x 오른쪽, y 뒤, z 위. 원점은 바닥 가운데, 앞면은 -y(뒷면 +y 가 벽에 붙는다). 화면에서는 오른쪽 앞 위에서 내려다본다.
크기 기준: 동물 키 약 2.6, 몸 폭 1.4. 의자 앉는 높이 .85, 식탁 1.45, 조리대 1.75, 침대 윗면 1.0.
"""
import shop_kit as K
from shop_kit import *

K._placing = False
WOOD, WOOD_D, WOOD_L = mat('C08D5C'), mat('6E4530'), mat('DDB583')      # 밝은 나무, 짙은 나무, 연한 나무
CREAM, WHITE, LINEN = mat('F3E8D3'), mat('FBF8F1'), mat('FFF4E2', MATTE)
PINK, PINK_L = mat('E8B9AC', MATTE), mat('F4D3C8', MATTE)               # 분홍 소파 천
NAVY, NAVY_D = mat('33497A', MATTE), mat('24345A')                      # 고급 집 천
GOLD, STEEL, BLACK = mat('D0A65A', METAL), mat('BFC5CB', METAL), mat('34323A')
BUTTER, SAGE, SKY = mat('F5DC96', MATTE), mat('9DB894', MATTE), mat('A9D3DF')
LEAF, LEAF_D, POT, SOIL = mat('5FA65A'), mat('3F8049'), mat('F1E3CF'), mat('6B4A38')
MARBLE, STONE = mat('F4F1EC', GLOSS), mat('CFC8BD')
GLOW, WATER, MIRROR = mat('FFE7AE', LIT), mat('7FD0E0', GLOSS), mat('DCECF3', GLOSS)
_items, _made = [], []


def item(limit=3000):
    def keep(make):
        _items.append((make.__name__, make, limit))
        return make
    return keep


def _export(name, limit):
    bm = K.bm
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=1e-5)
    bmesh.ops.triangulate(bm, faces=list(bm.faces))
    bmesh.ops.dissolve_degenerate(bm, dist=1e-5, edges=list(bm.edges))
    for e in bm.edges: e.smooth = len(e.link_faces) != 2 or e.calc_face_angle(0) < radians(50)
    lo, hi = [min(v.co[i] for v in bm.verts) for i in range(3)], [max(v.co[i] for v in bm.verts) for i in range(3)]
    tris, parts = len(bm.faces), []
    for part, keep in (('Main', 0), ('Back', 1), ('Left', 2)):
        copy = bm.copy()
        layer = copy.faces.layers.int['part']
        bmesh.ops.delete(copy, geom=[f for f in copy.faces if f[layer] != keep], context='FACES')
        if copy.faces:
            mesh = bpy.data.meshes.new(name+part)
            copy.to_mesh(mesh)
            for m in K._order: mesh.materials.append(m)
            obj = bpy.data.objects.new(part, mesh)
            scene.collection.objects.link(obj)
            w = obj.modifiers.new('n', 'WEIGHTED_NORMAL')
            w.keep_sharp, w.weight = True, 100
            parts.append(obj)
        copy.free()
    print('CHECK', name, 'tris', tris, 'lo', [round(v, 2) for v in lo], 'hi', [round(v, 2) for v in hi], flush=True)
    assert tris <= limit, name+' 삼각형이 너무 많음'
    bpy.ops.object.select_all(action='DESELECT')
    for o in parts: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(root/'shop3d/models/homes'/(name+'.glb')), use_selection=True, export_yup=True,
                              export_apply=True, export_texcoords=False, export_vertex_color='NONE')
    bmesh.ops.delete(bm, geom=list(bm.verts), context='VERTS')
    for o in parts: o.name = name+o.name
    _made.append((parts, lo, hi))


def run():
    args = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    want = [a for a in args if a != 'render']
    for name, make, limit in _items:
        if want and name not in want: continue
        make()
        _export(name, limit)
    if 'render' in args: _sheet(K._script)


def _sheet(name):
    """만든 것을 줄지어 놓고 게임과 같은 각도로 한 장에 찍는다"""
    n = max(1, round(sqrt(len(_made))))
    step = max([hi[0]-lo[0] for _, lo, hi in _made]+[hi[1]-lo[1] for _, lo, hi in _made])+1.2
    for i, (parts, lo, hi) in enumerate(_made):
        for o in parts: o.location = ((i % n)*step, -(i//n)*step, 0)
    mid = Vector(((n-1)*step/2, -((len(_made)-1)//n)*step/2, 1))
    scene.render.engine = 'CYCLES'
    scene.cycles.samples, scene.cycles.use_denoising = 16, True
    scene.render.resolution_x, scene.render.resolution_y = 1500, 1100
    scene.view_settings.view_transform = 'Standard'
    world = scene.world = bpy.data.worlds.new('w')
    world.use_nodes = True
    bg = next(q for q in world.node_tree.nodes if q.type == 'BACKGROUND')
    bg.inputs[0].default_value, bg.inputs[1].default_value = (.86, .89, .93, 1), .75
    sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN'))
    sun.data.energy, sun.data.angle = 2.3, .15
    sun.rotation_euler = (radians(38), radians(20), radians(15))
    scene.collection.objects.link(sun)
    bpy.ops.mesh.primitive_plane_add(size=step*(n+3), location=(mid.x, mid.y, -.005))
    cam = scene.camera = bpy.data.objects.new('c', bpy.data.cameras.new('c'))
    scene.collection.objects.link(cam)
    pos = mid+Vector((60, -60, 66))
    cam.data.type, cam.data.ortho_scale, cam.data.clip_end = 'ORTHO', step*(n+.3)*1.42, 500
    cam.location = pos
    cam.rotation_euler = (mid-pos).to_track_quat('-Z', 'Y').to_euler()
    scene.render.filepath = str(root/('.godot/%s.png' % name.replace('build_', '')))
    bpy.ops.render.render(write_still=True)


# ---------------- 여러 가구가 같이 쓰는 모양 ----------------
def legs(w, d, h, color, r=.09, inset=.16):
    for sx in (-1, 1):
        for sy in (-1, 1): disc(r, h, color, sx*(w/2-inset), sy*(d/2-inset), seg=10)


def knob(x, z, y, color=GOLD):
    ball(.06, color, x, y, z, 8)


def doors(w, z, h, y, color, n=2, pull=GOLD, gap=.05):
    """앞면(-y)에 붙는 문짝 n 개와 손잡이"""
    k = w/n
    for i in range(n):
        x = -w/2+k*(i+.5)
        box(k-gap, .07, h, color, .05, .02, x=x, y=y, z=z)
        s = 1 if i % 2 == 0 else -1
        tube([(x+s*(k/2-.17), y-.08, z+h/2-.16), (x+s*(k/2-.17), y-.08, z+h/2+.16)], .03, pull, 6)


def drawers(w, z, h, y, color, n=3, pull=GOLD, x=0, gap=.05):
    k = h/n
    for i in range(n):
        box(w, .07, k-gap, color, .05, .02, x=x, y=y, z=z+k*i+gap/2)
        tube([(x-.14, y-.08, z+k*(i+.5)), (x+.14, y-.08, z+k*(i+.5))], .03, pull, 6)


def chair(x, y, turn, wood=WOOD, seat=LINEN):
    """식탁·책상 의자. 앞면 -y (앉는 쪽)"""
    with at(x, y, 0, turn):
        legs(.95, .95, .8, wood, .06, .1)
        box(.98, .98, .12, wood, .1, .04, z=.74)
        box(.84, .84, .12, seat, .14, .05, z=.84)
        for s in (-1, 1): disc(.06, 1.0, wood, s*.4, .42, z=.84, seg=10)
        box(.9, .1, .34, wood, .05, .04, y=.42, z=1.46)


def lamp(z=0, r=.34, h=.95, body=GOLD):
    """탁상 등. z 는 놓는 면 높이"""
    disc(.2, .07, body, z=z, seg=16)
    disc(.045, h-.4, body, z=z+.04, seg=8)
    lathe([(r*.66, z+h), (r, z+h-.46), (r-.03, z+h-.46), (r*.62, z+h-.02)], GLOW, 18)
