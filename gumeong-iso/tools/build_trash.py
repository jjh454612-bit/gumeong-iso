"""Blender 5 -b -P tools/build_trash.py. Coordinates in millimetres before export."""
from pathlib import Path
from math import sin, cos, pi, exp

import json
import bpy
import bmesh
from mathutils import Vector, Matrix

root = Path(__file__).resolve().parents[1]
models = root/'shop3d/models'
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
verts, faces, styles = [], [], []
objects = []


def ring(points):
    start = len(verts)
    verts.extend(Vector(p) for p in points)
    return list(range(start, len(verts)))


def face(indices, color, smooth=True):
    faces.append(indices)
    styles.append((color, smooth))


def bridge(a, b, color, smooth=True):
    for j in range(len(a)):
        face([a[j-1], a[j], b[j], b[j-1]], color(j) if callable(color) else color, smooth)


def angles(n):
    return [2*pi*i/n for i in range(n)]


def material(hexcode):
    m = bpy.data.materials.new(hexcode)
    m.use_nodes = True
    shader = m.node_tree.nodes['Principled BSDF']
    shader.inputs['Base Color'].default_value = [((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(hexcode)] + [1]
    shader.inputs['Roughness'].default_value = .49
    return m


def save(name, palette, angle, limit):
    mesh = bpy.data.meshes.new(name)
    rotation = Matrix.Rotation(angle, 3, 'Z')
    points = [rotation @ v * .001 for v in verts]
    bounds = [(min(c), max(c)) for c in zip(*points)]
    origin = Vector([sum(c)/2 for c in bounds[:2]] + [bounds[2][0]])
    mesh.from_pydata([v-origin for v in points], [], faces)
    for c in palette.split():
        mesh.materials.append(material(c))
    for p, (c,s) in zip(mesh.polygons, styles):
        p.material_index, p.use_smooth = c,s
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.triangulate(bm, faces=list(bm.faces))
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    assert all(e.is_manifold and e.is_contiguous for e in bm.edges)
    assert all(f.calc_area()>1e-12 for f in bm.faces)
    assert all(f.smooth for f in bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    path = models/('trash_'+name+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(path), use_selection=True, export_yup=True,
                              export_texcoords=False, export_vertex_color='NONE')
    raw = path.read_bytes()
    doc = json.loads(raw[20:20+int.from_bytes(raw[12:16],'little')])
    assert len(doc['meshes'])==1 and len(doc['materials'])<=4
    primitives = doc['meshes'][0]['primitives']
    assert all('COLOR_0' not in p['attributes'] for p in primitives)
    tris = sum(doc['accessors'][p['indices']]['count']//3 for p in primitives)
    pos = [doc['accessors'][p['attributes']['POSITION']] for p in primitives]
    lo = [min(a['min'][i] for a in pos) for i in range(3)]
    hi = [max(a['max'][i] for a in pos) for i in range(3)]
    w,h,d = [round(y-x,6) for x,y in zip(lo,hi)]
    print('CHECK',name,tris,'W D H',w,d,h,'floor',lo[1],flush=True)
    assert tris<=1500 and max(w,d)<=limit and abs(lo[1])<1e-7
    objects.append(obj)
    verts.clear()
    faces.clear()
    styles.clear()


def loft(rows, color):
    loops = [ring(row) for row in rows]
    for i,(a,b) in enumerate(zip(loops,loops[1:])):
        bridge(a,b,color(i) if callable(color) else color)
    for i in (0,-1):
        face(loops[i],color(i) if callable(color) else color)


def cup():
    def axis(x,y,z):
        return (.99*x-.14*z,y,93+.14*x+.99*z)

    # Body and rolled lid share a continuous profile.
    profile = [(0,73),(0,84),(4,91),(12,94),(52,100),(90,104),
               (126,108),(160,111),(202,115),(241,118),(250,119),
               (251,125),(255,129),(263,130),(278,130),(284,126),
               (285,119),(283,113),(276,108),(275,101),(275,30)]
    def body(x,r,t):
        r -= 49*exp(-((x-126)/49)**2+7*(cos(t-2.38)-1))
        return axis(x,r*cos(t),r*sin(t))
    loft([[body(x,r,t) for t in angles(22)] for x,r in profile],
         lambda i: 0 if 0<=i<10 else 1)

    # Bend the straw around a circular elbow.
    path = [(270,0,0),(311,0,0),(345,0,0),(367,0,0),
            (379,-3,.47),(387,-11,.94),(401,-30,.94),
            (421,-57,.94),(437,-79,.94),(438,-81,.94)]
    loft([[axis(x+16*sin(a)*sin(t),16*cos(t),z+16*cos(a)*sin(t))
           for t in angles(12)] for x,z,a in path],lambda i: 2 if i%2==0 else 1)

    def spill(t,s,z):
        r = s*(1+.15*sin(3*t)+.09*cos(5*t))
        return (345+100*r*cos(t),-20+84*r*sin(t),z)
    loft([[spill(t,s,z) for t in angles(32)]
          for s,z in [(.89,0),(.98,2),(1,7),(.96,13),(.83,16)]],3)
    save('cup','FFEBC0 EFF2F6 ED3836 97502E',-.69,.52)


def bag():
    # Follow the outside around the lip and back into a silver pocket.
    sections = [(-195,148,6),(-190,151,11),(-160,150,12),(-146,147,21),
                (-120,144,56),(-88,143,80),(-40,143,91),(12,144,92),
                (63,145,85),(99,146,70),(123,148,54),(154,153,50),
                (179,157,54),(185,154,51),(181,145,42),(151,140,36),
                (118,130,34),(80,122,40),(45,112,42)]
    def wrapper(i,x,w,h,t):
        y = cos(t)
        wave = (10*cos(3*pi*y)+5*y)*max(0,(abs(x)-145)/40)
        return (x+wave,w*y, max(61,h)+sin(t)*h*(1+.29*y*y)+
                (7*sin(4*t+.3) if 10<=i<=15 else 0))
    loft([[wrapper(i,*section,t) for t in angles(32)]
          for i,section in enumerate(sections)],
         lambda i: 2 if i>=13 or i<0 else (1 if i in (4,5,6,10) else 0))
    for x,y,r in [(216,-62,18),(239,-22,11),(214,33,14),(254,58,9)]:
        loft([[(x+1.15*r*cos(a)*cos(t),y+r*cos(a)*sin(t),r*(.85*(sin(1.3)+sin(a))))
               for t in angles(8)] for a in (-1.3,-.48,.48,1.3)],3)
    save('bag','F46824 FFD343 C3CCD8 FFB642',-.99,.52)


def tissue():
    # Broad overlapping lobes on one continuous skin.
    lobes = [Vector(v).normalized() for v in [
        (-1,-.45,.32),(.05,-1,-.26),(.93,-.3,.22),
        (-.4,.6,.5),(.55,.85,-.25),(.05,-.26,1)]]
    def puff(a,t):
        n = Vector((cos(a)*cos(t),cos(a)*sin(t),sin(a)))
        r = 105+sum(51/(1+exp(19*(.885-n.dot(v)))) for v in lobes)
        return (r*n.x,r*n.y,.94*r*n.z)
    loft([[puff(pi*(i/20-.5),t) for t in angles(32)] for i in range(1,20)],0)
    # A folded ribbon with a rounded, curled free edge.
    def flap(a,t):
        x = -12+57*sin(t)
        r = 40+8*cos(t)+10*sin(t)**2
        return (x,-109-r*sin(a)-8*sin(t),28+r*cos(a)+16*sin(t))
    loft([[flap(a,t) for t in angles(12)] for a in
          (-1.3,-.85,-.4,0,.42,.84,1.26,1.68,2.1,2.52,2.94)],0)
    save('tissue','FFFAEC',-.84,.34)


cup()
bag()
tissue()
# Render the exported assets with the actual furniture.
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete()
scene.render.engine = 'CYCLES'
scene.cycles.samples = 12
scene.cycles.use_denoising = True
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = 'Standard'
scene.world = bpy.data.worlds.new('Sky')
scene.world.color = (.53,.54,.60)
bpy.ops.object.camera_add()
cam = scene.camera = bpy.context.object
cam.data.type = 'ORTHO'


def aim(obj, target):
    obj.rotation_euler = (Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()


for loc,power in [((-2,-3,5),235),((2,2,4),135)]:
    bpy.ops.object.light_add(type='AREA',location=loc)
    light = bpy.context.object
    light.data.energy = power
    light.data.shape = 'DISK'
    light.data.size = 3
    aim(light,(0,0,1))


def load(path):
    bpy.ops.import_scene.gltf(filepath=str(models/path))
    return next(o for o in bpy.context.selected_objects if o.type=='MESH')


def render(name,w,h,span,target,offset):
    cam.location = Vector(target)+Vector(offset)
    aim(cam,target)
    cam.data.ortho_scale = span
    scene.render.resolution_x = w
    scene.render.resolution_y = h
    scene.render.filepath = str(root/'.godot'/('trash_'+name+'.png'))
    bpy.ops.render.render(write_still=True)


items = [load('trash_'+n+'.glb') for n in ('cup','bag','tissue')]
items += [load(n+'.glb') for n in ('snack','cupcoffee')]
table = load('furniture/snack_table.glb')
bpy.ops.mesh.primitive_plane_add(size=50)
ground = bpy.context.object
ground.data.materials.append(material('E1D6C4'))
for o,(x,y) in zip(items,[(-.30,-.24),(.23,-.26),(.49,.105),(-.32,.274),(.116,.364)]):
    o.location = (x,y,1.2)
render('preview',1000,800,2.21,(0,0,1.14),(.28,-3,3.25))
for o in [table,*items[3:]]:
    o.hide_render = True
for o,x in zip(items,[-.52,.03,.53]):
    o.location = (x,0,0)
render('close',1260,420,1.61,(0,0,.085),(0,-3,1.95))
