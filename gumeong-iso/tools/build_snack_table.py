"""Run with Blender 5 in background to rebuild the furniture and catalog icon."""
from pathlib import Path
from math import pi
import bpy as b
from mathutils import Vector

root = Path(__file__).resolve().parents[1]
b.ops.wm.read_factory_settings(use_empty=True)
b.context.preferences.filepaths.save_version = 0
scene = b.context.scene
blue, rim, red = '147BCD', '095498', 'ED3933'
parts = []


def finish(color, bevel):
    obj = b.context.object
    parts.append(obj)
    mat = b.data.materials.get(color)
    if not mat:
        mat = b.data.materials.new(color)
        mat.use_nodes = True
        mat.diffuse_color = [((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(color)] + [1]
        shader = mat.node_tree.nodes['Principled BSDF']
        shader.inputs['Base Color'].default_value = mat.diffuse_color
        shader.inputs['Roughness'].default_value = .39
    obj.data.materials.append(mat)
    mod = obj.modifiers.new('Rounded molding', 'BEVEL')
    mod.width, mod.segments, mod.harden_normals = bevel, 2, True
    return obj


def disc(x, y, z, radius, height, color, bevel=.008):
    b.ops.mesh.primitive_cone_add(vertices=48 if radius > .5 else 20,
        radius1=radius, radius2=radius, depth=height, location=(x,y,z))
    return finish(color, bevel)


def box(center, size, color, bevel):
    b.ops.mesh.primitive_cube_add(size=1, location=center)
    b.context.object.dimensions = size
    b.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(color, bevel)


def bar(a, b_end, width, depth, color):
    a, end = Vector(a), Vector(b_end)
    o = box((a+end)/2, (width,depth,(end-a).length), color, min(width,depth)*.28)
    o.rotation_euler = (end-a).to_track_quat('Z','Y').to_euler()


def group(name, x=0, y=0, angle=0):
    b.ops.object.empty_add(type='PLAIN_AXES')
    parent = b.context.object
    parent.name = name
    parent.empty_display_size = .12
    for part in parts:
        part.parent = parent
    parent.location = (x,y,0)
    parent.rotation_euler.z = angle
    parts.clear()


disc(0,0,1.12,.72,.16,blue,.04)
disc(0,0,1.055,.724,.043,rim,.013)
disc(0,0,1.205,.055,.012,rim)
for x in (-1,1):
    for y in (-1,1):
        bar((x*.39,y*.39,.013),(x*.29,y*.29,1.07),.145,.145,blue)
group('Round table')

for side in (-1,1):
    box((0,0,.65),(.69,.66,.115),red,.052)
    for x in (-1,1):
        for y in (-1,1):
            bar((x*.31,y*.295,.01),(x*.255,y*.24,.63),.096,.096,red)
    # Slotted back with a slight recline and curved top rail.
    for i in range(-2,3):
        x = i*.144
        y = .30 - .045*(i/2)**2
        bar((x,y,.65),(x,y+.095,1.33),.092,.078,red)
    for i in range(-2,2):
        def point(j):
            return (j*.144,.395-.045*(j/2)**2,1.33-.035*(j/2)**2)
        bar(point(i),point(i+1),.135,.107,red)
    group('Plastic chair', side*.99, side*.15, -side*pi/2+.15)

b.ops.wm.save_as_mainfile(filepath=str(root/'art/SnackTable.blend'))

b.ops.object.select_all(action='SELECT')
b.ops.object.convert(target='MESH')
b.context.view_layer.objects.active = next(o for o in scene.objects if o.type=='MESH')
b.ops.object.select_by_type(type='MESH')
b.ops.object.join()
obj = b.context.object
obj.name = 'SnackTable'
b.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
b.ops.object.transform_apply(location=True, rotation=True, scale=True)
b.ops.export_scene.gltf(filepath=str(root/'shop3d/models/furniture/snack_table.glb'),
                        use_selection=True, export_yup=True, export_texcoords=False)

scene.render.engine = 'CYCLES'
scene.cycles.samples = 20
scene.cycles.use_denoising = True
scene.render.resolution_x = scene.render.resolution_y = 320
scene.render.resolution_percentage = 100
scene.render.film_transparent = True
scene.view_settings.view_transform = 'Standard'
scene.world = b.data.worlds.new('Sky')
scene.world.color = (.54,.54,.61)


def aim(o):
    o.rotation_euler = (Vector((0,0,.86))-o.location).to_track_quat('-Z','Y').to_euler()


b.ops.object.camera_add(location=(4,-8,6))
scene.camera = b.context.object
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 3.23
aim(scene.camera)
for pos, power in [((-3,-4,6),480),((3,2,4),300)]:
    b.ops.object.light_add(type='AREA', location=pos)
    light = b.context.object
    light.data.energy, light.data.size = power, 4
    aim(light)
scene.render.filepath = str(root/'art/blender_ui/snack_table.png')
b.ops.render.render(write_still=True)

