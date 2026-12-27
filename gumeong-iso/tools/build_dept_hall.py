"""백화점 한 층의 바닥과 안 사라지는 벽 둘 (13×18칸). 배치도: 양쪽 매장 4칸, 가운데 5칸, 엘리베이터 앞 가로 길 3칸."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from shop_kit import *
import shop_kit

C = 21.6/7
W, D, H = 13*C, 18*C, 6.6
STONE, CREAM, SAND = mat('D8C8B0'), mat('E9DCC8', GLOSS), mat('CDB595', GLOSS)
BLUSH = mat('D9AE8C', GLOSS)
GOLD, WALLC, PANEL = mat('D9B566', METAL), mat('EFE3D0'), mat('F8F1E4')
MOCHA = mat('BFA27E', SATIN)


def ring(r0, r1, color, z, x, y, n=64):
    m = shop_kit._stack[-1]
    for i in range(n):
        a, b = 2*pi*i/n, 2*pi*(i+1)/n
        f = bm.faces.new([bm.verts.new((x+r*cos(t), y+r*sin(t), z)) for r, t in ((r0, a), (r1, a), (r1, b), (r0, b))])
        f.material_index = color


def hall_floor():
    """은은한 대리석: 큰 타일에 가는 줄눈, 가운데 길 둘레에 금색 줄, 분수 자리에 둥근 무늬"""
    box(W, D, .3, STONE, .1, .04, z=-.3)
    tile = [(-W/2+C*(i+.5), D/2-C*(j+.5), C-.05, C-.05) for i in range(13) for j in range(18)]
    quads(tile, CREAM, .012)
    x = 2.5*C-.35
    for y0, y1 in ((D/2-.5, D/2-9*C+.35), (D/2-12*C-.35, -D/2+.5)):
        for k, w, c in ((0, .34, SAND), (.32, .09, GOLD)):
            a, t, b = x-k, y0-k, y1+k
            quads([(s*a, (t+b)/2, w, t-b+w) for s in (-1, 1)]+[(0, q, 2*a-w, w) for q in (t, b)], c, .024)
    for y in (D/2-4.5*C, D/2-15*C):
        ring(.01, 5.3, CREAM, .026, 0, y)
        for r0, r1, c in ((5.0, 5.12, GOLD), (4.45, 4.9, SAND), (4.2, 4.28, GOLD)): ring(r0, r1, c, .032, 0, y)
        for i in range(16):
            a = 2*pi*i/16
            with at(0, y, 0, turn=22.5*i):
                m = shop_kit._stack[-1]
                f = bm.faces.new([bm.verts.new(m @ Vector(p)) for p in ((2.2, -.0, .032), (3.1, -.42, .032), (4.05, 0, .032), (3.1, .42, .032))])
                f.material_index = SAND if i % 2 else BLUSH


def hall_wall(length, WALLC, PANEL):
    """길이 방향이 x, 앞면이 -y 인 벽"""
    box(length, .4, H, WALLC, .06, .03, y=.2)
    box(length, .56, .5, MOCHA, .06, .05, y=.12)
    box(length, .62, .34, GOLD, .08, .06, y=.1, z=H-.3)
    n = round(length/(3*C))
    k = length/n
    for i in range(n):
        x = -length/2+k*(i+.5)
        box(k-1.1, .08, H-2.0, PANEL, .1, .03, x=x, y=-.02, z=1.0)
        frame(k-1.35, H-2.25, .045, GOLD, .12, y=-.07, z=1.0+(H-2.0)/2, x=x)
    for i in range(n+1):
        x = -length/2+k*i
        box(.62, .5, H, MOCHA, .1, .05, x=max(-length/2+.31, min(length/2-.31, x)), y=.02)


def finish_part(name):
    bmesh.ops.triangulate(bm, faces=list(bm.faces))
    for e in bm.edges: e.smooth = len(e.link_faces) != 2 or e.calc_face_angle(0) < radians(50)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    for m in shop_kit._order: mesh.materials.append(m)
    o = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(o)
    o.modifiers.new('n', 'WEIGHTED_NORMAL').keep_sharp = True
    print('CHECK', name, len(mesh.polygons), flush=True)
    bm.clear()


hall_floor(); finish_part('Floor')
with at(0, D/2, 0): hall_wall(W, mat('F0E4D2'), mat('FBF4E8'))
finish_part('Back')
with at(-W/2, 0, 0, turn=90): hall_wall(D, mat('F4E9D8'), mat('FFF9EE'))
finish_part('Left')
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=str(root/'shop3d/models/shops/dept_hall.glb'), export_yup=True, export_apply=True, export_texcoords=False)
