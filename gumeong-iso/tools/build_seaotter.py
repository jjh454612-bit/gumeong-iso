"""Rebuild the striped sleeves and paws on the shared sea otter GLB in Blender."""
from pathlib import Path
import bpy
from mathutils import Vector

path = Path(__file__).resolve().parents[1] / 'shop3d/models/seaotter.glb'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(path))

for name, sign in [('ArmL', -1), ('ArmR', 1)]:
    arm = bpy.data.objects[name]
    parts = []
    # Sleeve, cream stripe, and rounded paw along the same shoulder axis.
    for color, x, z, width, depth, height in [
        ('63BDAF', .658, 1.012, .194, .202, .248),
        ('FFF3D7', .724, .907, .188, .196, .085),
        ('A68B7B', .844, .761, .144, .162, .247),
    ]:
        bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12)
        part = bpy.context.object
        part.location = (sign*x, -.06, z)
        part.rotation_euler.y = -sign*.56
        part.scale = (width, depth, height)
        part.data.materials.append(bpy.data.materials[color])
        bpy.ops.object.shade_smooth()
        parts.append(part)
    bpy.ops.object.select_all(action='DESELECT')
    arm.data = bpy.data.meshes.new(name)
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    for part in parts:
        part.select_set(True)
    bpy.ops.object.join()

bpy.ops.export_scene.gltf(filepath=str(path), export_format='GLB', export_texcoords=False)

