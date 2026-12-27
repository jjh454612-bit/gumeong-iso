"""Run with Blender -b -P tools/build_cart_rack.py."""
import json
import struct
from math import cos, sin, pi
from pathlib import Path

import bpy
from mathutils import Vector

root = Path(__file__).resolve().parents[1]
output = root / "shop3d/models/store/카트거치대.glb"
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
verts, faces = [], []


def point(x, y, z):
    # Game coordinates to Blender
    verts.append((x, -z, y))
    return len(verts) - 1


def tube(path):
    # Each station supplies the center and two perpendicular radial axes.
    last = None
    for center, u, v in path:
        ring = []
        for i in range(10):
            a = i * pi / 5
            ring.append(point(*(Vector(center) + .055 * (
                cos(a) * Vector(u) + sin(a) * Vector(v)))))
        if last:
            for i in range(10):
                faces.append((last[i-1], last[i], ring[i], ring[i-1]))
        last = ring


for z in (-1.7, 0, 1.7):
    path = []

    def station(x, y, angle):
        path.append(((x, y, z), (sin(angle), cos(angle), 0), (0, 0, 1)))

    station(.055, .02, -pi/2)
    for x, r, steps, start in ((.235, .18, 4, -pi/2), (2.285, .36, 6, 0)):
        for j in range(steps + 1):
            angle = start + j * pi / (2 * steps)
            station(x + r*sin(angle), 1.295 - r + r*cos(angle), angle)
    station(2.645, .02, pi/2)
    tube(path)

tube([((.055, .91, z), (1, 0, 0), (0, 1, 0)) for z in (-1.7, 1.7)])
smooth_count = len(faces)

# One open-bottom plate with two wheel bays. Emit only exposed walls.
xs = (0, .13, 2.57, 2.7)
zs = (-1.77, -1.63, -.07, .07, 1.63, 1.77)
grid = {(i, j, k): point(x, k*.035, z)
        for i, x in enumerate(xs) for j, z in enumerate(zs) for k in range(2)}
cells = {(i, j) for i in range(3) for j in range(5) if i != 1 or j % 2 == 0}
for i, j in sorted(cells):
    corners = [(i, j), (i, j+1), (i+1, j+1), (i+1, j)]
    faces.append(tuple(grid[c + (1,)] for c in corners))
    for a, b in zip(corners, corners[1:] + corners[:1]):
        if (i + a[1]-b[1], j + b[0]-a[0]) not in cells:
            faces.append((grid[a+(1,)], grid[a+(0,)], grid[b+(0,)], grid[b+(1,)]))

mesh = bpy.data.meshes.new("카트거치대")
mesh.from_pydata(verts, [], faces)
mesh.update()
for f in mesh.polygons:
    f.use_smooth = f.index < smooth_count
obj = bpy.data.objects.new(mesh.name, mesh)
scene.collection.objects.link(obj)
mat = bpy.data.materials.new("ADB5B5")
mat.diffuse_color = tuple(((v/255 + .055)/1.055)**2.4 for v in (173,181,181)) + (1,)
mat.metallic = 0
mat.roughness = .86
mat.use_nodes = True
shader = mat.node_tree.nodes.get('Principled BSDF')
shader.inputs['Base Color'].default_value = mat.diffuse_color
shader.inputs['Metallic'].default_value = 0
shader.inputs['Roughness'].default_value = .86
mat.use_backface_culling = True
mesh.materials.append(mat)
bpy.ops.export_scene.gltf(filepath=str(output), export_format='GLB',
                          export_texcoords=False, export_vertex_color='NONE')
data = output.read_bytes()
doc = json.loads(data[20:20+struct.unpack_from('<I', data, 12)[0]])
assert len(doc['meshes']) == len(doc['materials']) == 1
assert doc['materials'][0]['name'] == 'ADB5B5' and 'images' not in doc
pbr = doc['materials'][0]['pbrMetallicRoughness']
assert pbr['metallicFactor'] == 0
assert all(abs(a-b) < 1e-5 for a,b in zip(pbr['baseColorFactor'], mat.diffuse_color))
prim, = doc['meshes'][0]['primitives']
assert 'COLOR_0' not in prim['attributes']
pos = doc['accessors'][prim['attributes']['POSITION']]
tris = doc['accessors'][prim['indices']]['count']//3
assert tris <= 900
print('bounds', pos['min'], pos['max'], 'faces', len(faces), 'triangles', tris)

# Preview only
scene.render.engine = 'CYCLES'
scene.cycles.samples = 12
scene.cycles.use_denoising = True
scene.view_settings.view_transform = 'Standard'
scene.world = bpy.data.worlds.new('Sky')
scene.world.use_nodes = True
scene.world.node_tree.nodes.get('Background').inputs[0].default_value = (.55,.58,.6,1)
bpy.ops.mesh.primitive_plane_add(size=100, location=(0,0,-.001))
floor = bpy.data.materials.new('Ground')
floor.diffuse_color = (.98,.98,.98,1)
bpy.context.object.data.materials.append(floor)
target = Vector((1.35,0,.6))
bpy.ops.object.light_add(type='AREA', location=(3, -3, 6))
light = bpy.context.object
light.data.energy = 320
light.data.size = 4
light.rotation_euler = (target-light.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=target + Vector((7,3,4)))
scene.camera = cam = bpy.context.object
cam.rotation_euler = (target-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.lens = 55
scene.render.resolution_x = 960
scene.render.resolution_y = 768
scene.render.filepath = str(root / '.godot/cart_rack_preview.png')
bpy.ops.render.render(write_still=True)
