"""Run with Blender -b -P tools/build_ramen.py from the game root."""
from pathlib import Path
from math import pi, sin, cos, tau
import bpy as b
import bmesh
from mathutils import Vector

root = Path(__file__).resolve().parents[1]
b.ops.wm.read_factory_settings(use_empty=True)
verts, faces, colors = [], [], []
red, dark, coral = 'e63d2e', 'bf2922', 'ff5940'
cream, gold, broth, noodle = 'fff1cd', 'ffb62b', 'df661a', 'ffdb64'
green, pink = '24954a', 'ff6681'


def ring(points):
    start = len(verts)
    verts.extend(points)
    return list(range(start, len(verts)))


def face(indices, color):
    faces.append(indices)
    colors.append(color)


def bridge(a, c, color):
    for i in range(len(a)):
        face([a[i-1], a[i], c[i], c[i-1]], color)


def solid(rows, color):
    face(rows[0], color)
    for a, c in zip(rows, rows[1:]):
        bridge(a, c, color)
    face(rows[-1], color)


# Work in front-view coordinates (horizontal, height, depth).
# Broad facets taper into tucked corners at both ends of the pillow.
rows = []
for z, w, d, tuck in [(28,125,3,0),(43,121,26,9),(66,110,47,-6),
                      (111,114,54,2),(163,115,55,0),(216,114,54,-2),
                      (251,110,46,7),(277,122,24,-9),(290,125,3,0)]:
    points = []
    for side in (1,-1):
        for x, y in [(-1,.20),(-.92,.68),(-.66,.94),(-.32,.99),
                     (0,1),(.32,.99),(.66,.94),(.92,.68),(1,.20)]:
            fold = tuck if abs(x)==.92 else 0
            points.append((side*x*w,z+fold,side*(d*y+fold*.64)))
    rows.append(ring(points))
solid(rows,red)

# One continuous corrugated strip per seal, with a serrated cut edge.
for end in (0,318):
    rows = []
    for i in range(39):
        edge = (i%2)*6
        profile = [(edge,3),(10,3),(12,5),(14,3),(16,3),(18,5),
                   (20,3),(22,3),(24,5),(26,3),(30,3)]
        rows.append(ring([((i-19)*125/19,end+(-h if end else h),s*d)
                          for s in (1,-1) for h,d in (profile if s==1 else profile[::-1])]))
    face(rows[0],red)
    for a,c in zip(rows,rows[1:]):
        for k in range(len(a)):
            j = min(k,22-k)
            face([a[k-1],a[k],c[k],c[k-1]],coral if j in (3,6,9) else dark if j in (2,5,8) else red)
    face(rows[-1],red)


def tube(path, radius, color, sides=7):
    path = list(map(Vector,path))
    rings = []
    for i,p in enumerate(path):
        tangent = (path[min(i+1,len(path)-1)]-path[max(i-1,0)]).normalized()
        u = tangent.cross(Vector((0,0,1))).normalized()
        v = tangent.cross(u)
        r = radius[i] if isinstance(radius,list) else radius
        rings.append(ring([p+r*(u*cos(tau*j/sides)+v*sin(tau*j/sides)) for j in range(sides)]))
    solid(rings,color)


# Shallow relief so the bowl reads from both the shelf and the icon camera.
def oval(z,w,h,d,tilt=0,n=20):
    return ring([(w*cos(tau*i/n),z+h*sin(tau*i/n),d-tilt*sin(tau*i/n)) for i in range(n)])


solid([oval(74,37,11,51),oval(74,37,11,63),oval(78,40,12,65)],cream)
last = oval(99,48,25,56,10)
face(last,gold)
for z,w,h,d,t,c in [(121,72,34,58,12,gold),(140,81,38,59,13,gold),
                    (145,83,38,59,13,red),(154,87,40,60,13,cream),
                    (158,87,40,63,13,cream),(158,80,35,64,11,cream),
                    (154,77,33,63,9,cream)]:
    new = oval(z,w,h,d,t)
    bridge(last,new,c)
    last = new
# Recess the reverse into the wrapper, keeping the soup surface visible.
face(last,broth)
for k,w in enumerate([43,61,66,60,41]):
    path = []
    for j in range(25):
        x = w*(j/12-1)
        z = 133+10.5*k+4*sin(.155*x+k*.8)+1.6*sin(.33*x)
        path.append((x,z,66-(z-154)*.27))
    tube(path,3.3,noodle,6)

for x,z in [(-28,160),(-9,144),(-8,171),(5,158),(-20,151),(57,165),(-61,148)]:
    d = 71-(z-154)*.27
    solid([ring([(x+6*cos(i*tau/8),z+4.6*sin(i*tau/8)+h,d+h) for i in range(8)])
           for h in (-3,3)],green)

# Scalloped fish cake and pink spiral.
solid([ring([(32+(19+2*(j%2))*cos(j*tau/28),144+(15+2*(j%2))*sin(j*tau/28)+h,d)
             for j in range(28)]) for h,d in [(-3,68),(0,78)]],cream)
tube([(32+(.5+j*.46)*cos(j*.44),144+(.5+j*.35)*sin(j*.44),78.5)
      for j in range(29)],1.65,pink,5)
for x,s in [(-34,.73),(0,1),(31,.64)]:
    tube([(x+a*s,190+h*s,55-h*s*.05) for a,h in
          [(0,0),(4,12),(2,20),(-9,31),(-12,43),(-6,53),(5,56),
           (14,51),(16,43),(11,37),(5,38),(3,44)]],
         [r*s for r in [3,5,5,5,5,4,4,4,3,3,2,1]],'ff9964')

mesh = b.data.meshes.new('ramen')
scale = .336/250
mesh.from_pydata([(x*scale,(12-d)*scale,z*scale) for x,z,d in verts],[],faces)
palette = list(dict.fromkeys(colors))
for col in palette:
    m = b.data.materials.new(col)
    m.diffuse_color = [((c/255+.055)/1.055)**2.4 for c in bytes.fromhex(col)]+[1]
    m.roughness = .74
    m.use_nodes = True
    shader = m.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = m.diffuse_color
    shader.inputs['Roughness'].default_value = .74
    mesh.materials.append(m)
for poly,col in zip(mesh.polygons,colors):
    poly.material_index = palette.index(col)
bm = bmesh.new()
bm.from_mesh(mesh)
bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
assert all(e.is_manifold for e in bm.edges)
bm.to_mesh(mesh)
bm.free()
obj = b.data.objects.new('Body',mesh)
scene = b.context.scene
scene.collection.objects.link(obj)
b.ops.export_scene.gltf(filepath=str(root/'shop3d/models/ramen.glb'),export_texcoords=False)
scene.render.engine = 'CYCLES'
scene.cycles.samples = 32
scene.cycles.use_denoising = True
scene.render.resolution_x = scene.render.resolution_y = 176
scene.render.resolution_percentage = 100
scene.render.film_transparent = True
scene.view_settings.view_transform = 'Standard'
scene.world = b.data.worlds.new('Fill')
scene.world.color = (.52,.51,.50)
target = Vector((0,0,159*scale))
b.ops.object.camera_add(location=(0,-3,target.z),rotation=(pi/2,0,0))
cam = scene.camera = b.context.object
cam.data.type = 'ORTHO'
cam.data.ortho_scale = .49
for pos,power in [((-3,-4,5),430),((4,-3,2),145),((1,2,4),350)]:
    b.ops.object.light_add(type='AREA',location=pos)
    light = b.context.object
    light.data.energy,light.data.size = power,4
    light.rotation_euler = (target-light.location).to_track_quat('-Z','Y').to_euler()
scene.render.filepath = str(root/'art/blender_ui/ramen.png')
b.ops.render.render(write_still=True)

