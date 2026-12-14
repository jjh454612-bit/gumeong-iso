"""Run from project root with blender -b -P tools/render_staff_help.py."""
import bpy
from pathlib import Path

bpy.ops.wm.read_factory_settings(use_empty=True)
s = bpy.context.scene
s.render.engine = 'CYCLES'
s.cycles.samples = 24
s.render.film_transparent = True
s.render.image_settings.color_mode = 'RGBA'
s.render.resolution_x = s.render.resolution_y = 256
s.render.resolution_percentage = 100
s.view_settings.view_transform = 'Standard'
s.view_settings.exposure = .65
s.world = bpy.data.worlds.new('Fill')
s.world.color = (.76, .76, .76)
bpy.ops.object.camera_add(location=(0, 0, 6))
s.camera = bpy.context.object
s.camera.data.type = 'ORTHO'
s.camera.data.ortho_scale = 2.35
bpy.ops.object.light_add(type='SUN', rotation=(.5, .4, 0))
bpy.context.object.data.energy = 2
bpy.context.object.data.angle = .4

def paint(obj, color):
    mat = bpy.data.materials.new(color)
    mat.diffuse_color = tuple((v/255)**2.2 for v in bytes.fromhex(color)) + (1,)
    mat.use_nodes = True
    mat.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = mat.diffuse_color
    obj.data.materials.append(mat)

for radius, y, z, color in [(1, -.055, 0, 'A8562C'), (.99, .015, .09, 'FFBE62'),
                             (.87, .02, .16, '259D9C')]:
    bpy.ops.mesh.primitive_cylinder_add(vertices=96, radius=radius, depth=.2, location=(0,y,z))
    obj = bpy.context.object
    bevel = obj.modifiers.new('Soft edge', 'BEVEL')
    bevel.width = .09
    bevel.segments = 8
    paint(obj, color)

bpy.ops.object.text_add(location=(0, .02, .29))
mark = bpy.context.object
mark.data.body = '?'
mark.data.align_x = mark.data.align_y = 'CENTER'
mark.data.size = 1.72
mark.data.extrude = .035
mark.data.bevel_depth = .04
mark.data.bevel_resolution = 6
paint(mark, 'FFF4CF')
s.render.filepath = str(Path('art/blender_ui/staff_help.png').resolve())
bpy.ops.render.render(write_still=True)
