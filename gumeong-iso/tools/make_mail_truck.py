"""Build the postal van with Blender 5 in background mode. Front is -X."""
import bpy
from math import pi, sin, cos
from mathutils import Vector
from pathlib import Path

root = Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
parts = []
mats = {}

def finish(o, color, bevel=0):
    if color not in mats:
        m = bpy.data.materials.new(color)
        rgb = [((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(color)]
        m.diffuse_color = (*rgb, .14 if color == glass else 1)
        m.use_nodes = True
        shader = m.node_tree.nodes.get('Principled BSDF')
        shader.inputs['Base Color'].default_value = (*rgb, 1)
        shader.inputs['Roughness'].default_value = .69
        if color == glass:
            shader.inputs['Alpha'].default_value = .14
            m.surface_render_method = 'BLENDED'
        mats[color] = m
    o.data.materials.append(mats[color])
    if bevel:
        mod = o.modifiers.new('Round','BEVEL')
        mod.width, mod.segments = bevel, 2
        bpy.ops.object.modifier_apply(modifier=mod.name)
    parts.append(o)
    return o

def box(p, dims, color, bevel=.03, angle=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=p)
    o = bpy.context.object
    o.dimensions = dims
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.rotation_euler.y = angle
    return finish(o,color,bevel)

def disc(p,r,d,c,axis='y',b=.02):
    rot = (pi/2,0,0) if axis=='y' else (0,pi/2,0)
    bpy.ops.mesh.primitive_cylinder_add(vertices=16,radius=r,depth=d,location=p,rotation=rot)
    return finish(bpy.context.object,c,b)

def bar(a,b,w,c):
    a,b = Vector(a),Vector(b)
    o = box((a+b)/2,(w,w,(a-b).length+w*.45),c,w*.2)
    o.rotation_euler = (b-a).to_track_quat('Z','Y').to_euler()

def group(name, pivot):
    bpy.ops.object.select_all(action='DESELECT')
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = o.data.name = name
    bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
    bpy.context.scene.cursor.location = pivot
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    parts.clear()

red,edge,shade = 'ec5144','ff6855','ab342d'
cream,metal,ink = 'fff2d9','d2bcaa','393439'
glass = 'a1dcea'
# Cargo box, running board, sloped hood and cab
box((1.46,0,2.77),(3.08,3.16,4.04),red,.27)
box((0,0,.88),(5.96,2.91,.38),shade,.15)
box((-2.57,0,1.67),(1.27,3,1.85),red,.24)
box((-2.53,0,2.45),(1.27,2.96,.45),red,.16,-.29)
box((-1,0,1.18),(2.24,2.96,.66),red,.1)
box((-1.06,0,4.28),(2.14,3.08,.42),red,.2)
box((-.2,0,2.85),(.33,3.03,2.89),red,.11)
box((-2.225,0,3.415),(.025,2.81,1.56),glass,0,.30)
box((-2.06,0,2.4),(.73,2.77,.32),ink,.1)
for s in [-1,1]:
    y = s*1.43
    bar((-2.49,y,2.59),(-1.97,y,4.24),.19,red)
    bar((-2.38,y,2.54),(-1.88,y,4.11),.09,ink)
    box((-1.04,s*.69,1.53),(1.06,1.13,.31),ink,.13)
    box((-.53,s*.69,2.19),(.29,1.13,1.58),ink,.14)
    box((1.49,s*1.59,2.16),(2.55,.085,.13),edge,.04)
    # Letter emblem, raised fold lines
    box((1.48,s*1.59,3.33),(1.59,.044,1.08),cream,.02)
    for k in [-1,1]:
        bar((1.48,s*1.617,3.18),(1.48+k*.8,s*1.617,3.87),.065,red)
        bar((1.48+k*.8,s*1.616,2.79),(1.48+k*.23,s*1.616,3.36),.054,red)
    # Wheel arches
    for x in [-1.86,1.81]:
        for j in range(8):
            a = (j+.5)*pi/8
            box((x+.94*cos(a),s*1.547,.69+.94*sin(a)),(.166,.245,.397),edge,.025,-a)
    disc((-3.19,s*1.04,1.68),.322,.13,metal,'x',.045)
    disc((-3.27,s*1.04,1.68),.254,.085,'ffedac','x',.038)
    box((-3.215,s*1.04,1.19),(.11,.31,.155),'ffa334',.045)
    box((-3.36,s*.78,.88),(.16,.195,.53),metal,.05)
    box((3.008,s*.579,2.667),(.052,1.16,3.33),shade,.024)
    box((3.033,s*.58,2.667),(.065,1.115,3.267),red,.03)
    for h in [1.55,3.88]:
        box((3.087,s*1.129,h),(.135,.287,.185),metal,.045)
    box((3.11,s*.225,2.42),(.105,.102,.38),metal)
    box((3.005,s*1.329,1.52),(.13,.327,.65),metal,.06)
    for h,c in [(1.41,shade),(1.66,'ff4025')]:
        box((3.08,s*1.329,h),(.092,.25,.236),c,.04)
for x in [-3.16,2.98]:
    box((x,0,.89),(.405,3.245,.39),cream,.115)
    box((x+(.22 if x>0 else -.22),0,.788),(.075,.82,.345),'fff9e9')
box((-3.21,0,1.49),(.23,1.376,.684),metal,.114)
box((-3.31,0,1.49),(.08,1.215,.507),ink,.037)
for h in [1.405,1.575]:
    box((-3.363,0,h),(.05,1.217,.053),cream,.018)
bpy.ops.mesh.primitive_torus_add(major_segments=16,minor_segments=6,major_radius=.35,minor_radius=.055,location=(-1.89,-.69,2.77),rotation=(0,-.92,0))
finish(bpy.context.object,ink)
bar((-2.24,-.69,2.47),(-1.88,-.69,2.77),.13,ink)
group('Body',(0,0,0))

for s in [-1,1]:
    box((-1.237,s*1.462,1.787),(1.93,.155,1.51),red,.072)
    box((-1.335,s*1.47,2.473),(2.131,.158,.278),red,.074)
    box((-.635,s*1.569,2.28),(.393,.081,.116),metal)
    box((-.335,s*1.466,3.343),(.151,.146,1.682),red)
    box((-1.171,s*1.467,4.108),(1.84,.143,.146),red)
    bar((-2.321,s*1.46,2.55),(-1.848,s*1.46,4.093),.132,red)
    bar((-2.104,s*1.53,2.483),(-2.19,s*1.861,2.815),.079,metal)
    box((-2.186,s*1.885,2.87),(.188,.32,.49),metal,.08)
    box((-2.09,s*1.885,2.87),(.035,.254,.397),'a2b6bb')
    group('Door' if s<0 else 'Passenger',(-2.24,s*1.51,2.5))
    for x in [-1.86,1.81]:
        center = (x,s*1.464,.705)
        disc(center,.705,.472,'302e30',b=.089)
        disc((x,s*1.706,.705),.409,.071,metal)
        disc((x,s*1.754,.705),.325,.054,'867568')
        disc((x,s*1.786,.705),.236,.094,cream,b=.045)
        for j in range(6):
            a = j*pi/3
            box((x+.312*cos(a),s*1.786,.705+.312*sin(a)),(.165,.043,.063),metal,.015,-a)
        group('Wheel'+('L' if s<0 else 'R')+('Front' if x<0 else 'Rear'),center)

bpy.ops.wm.save_as_mainfile(filepath=str(root/'art/MailTruck.blend'))
bpy.ops.export_scene.gltf(filepath=str(root/'shop3d/models/works/MailTruck.glb'),export_format='GLB',export_animations=False)
