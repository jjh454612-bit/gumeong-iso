"""Blender 5: build five separate GLBs, an editable scene and a studio preview."""
import bpy as b
from math import pi, sin, cos, atan2
from mathutils import Vector
from pathlib import Path

b.ops.wm.read_factory_settings(use_empty=True)
b.context.preferences.filepaths.save_version = 0
root = Path(__file__).resolve().parents[1]
scene = b.context.scene
out = root / 'shop3d/models'
parts = []
cream, pink, mint, teal = 'FFF2D5','F28E91','A5DFD1','488F91'
oak, honey, edge, dark, gold = 'C88049','F6BE75','92502E','593630','FFCC58'

def finish(c, bevel=0):
    o = b.context.object
    parts.append(o)
    m = b.data.materials.get(c)
    if not m:
        m = b.data.materials.new(c)
        m.use_nodes = True
        p = m.node_tree.nodes.get('Principled BSDF')
        col = [((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(c)]
        alpha = {'B1ECFF':.26, 'A5DAEC':.22, 'DDF7F8':.34}.get(c,1)
        m.diffuse_color = (*col,alpha)
        p.inputs['Base Color'].default_value = (*col,1)
        p.inputs['Roughness'].default_value = .28 if c==gold or alpha<1 else .59
        p.inputs['Alpha'].default_value = alpha
        if alpha<1: m.surface_render_method='BLENDED'
        if c==gold: p.inputs['Metallic'].default_value=.38
    o.data.materials.append(m)
    if bevel:
        mod=o.modifiers.new('Soft edges','BEVEL')
        mod.width=bevel
        mod.segments=3
        mod.harden_normals=True
    return o

def box(x,d,z,w,t,h,c,r=.025,a=0):
    b.ops.mesh.primitive_cube_add(size=1,location=(x,-d,z))
    o=finish(c,r)
    o.dimensions=(w,t,h)
    b.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.rotation_euler.y=a
    return o

def disc(x,d,z,r,t,c):
    b.ops.mesh.primitive_cylinder_add(vertices=48,radius=r,depth=t,location=(x,-d,z),rotation=(pi/2,0,0))
    return finish(c,min(.025,t*.24))

def line(x,d,z,X,Z,w,c):
    box((x+X)/2,d,(z+Z)/2,w,w,((x-X)**2+(z-Z)**2)**.5,c,w*.32,atan2(X-x,Z-z))

def export(name,offset,scale=1):
    b.ops.object.select_all(action='DESELECT')
    for o in parts: o.select_set(True)
    b.context.view_layer.objects.active=parts[0]
    b.ops.object.convert(target='MESH')
    b.ops.object.join()
    o=b.context.object
    o.name=name
    b.ops.object.transform_apply(location=True,rotation=True,scale=True)
    dest=out if name=='slush_cup' else out/'furniture'
    b.ops.export_scene.gltf(filepath=str(dest/(name+'.glb')),use_selection=True,export_yup=True)
    o.location=(offset,0,1.94)
    o.scale=(scale,)*3
    parts.clear()

# Calendar, with a sloping tear-off pad and wire loops
for s in (-1,1):
    line(0,.08,1.39,s*.78,.72,.044,edge)
disc(0,.105,1.38,.092,.15,honey)
for i in range(3):
    o=box(0,.04+i*.045,-.22,1.69,.045,1.87,('DEB790','FFE1B3',cream)[i],.018)
    o.rotation_euler.x=i*.019
box(0,.15,.58,1.73,.13,.34,pink,.045)
box(0,.12,.78,1.91,.14,.11,honey,.05)
for i in range(5):
    b.ops.mesh.primitive_torus_add(major_radius=.14,minor_radius=.03,major_segments=24,minor_segments=8,location=((i-2)*.354,-.145,.73),rotation=(0,pi/2,0))
    finish('89757A')
for i in range(7):
    x=(i-3)*.21
    box(x,.161,.27,.157,.028,.071,pink if i in (0,6) else mint)
    for j in range(5):
        if 2<=j*7+i<33:
            z=.09-j*.246
            box(x,.159-z*.038,z,.211,.028,.247,'D0A486',.008)
            box(x,.175-z*.038,z,.19,.018,.225,pink if i in (0,6) else mint if (i,j) in [(2,3),(5,1)] else 'FFFAE6',.007)
export('wall_calendar',-5.6)

def dial(d,z,r,trim,ink,cap):
    disc(0,d,z,r,.18,trim)
    disc(0,d+.09,z,r*.87,.045,ink)
    disc(0,d+.116,z,r*.836,.045,cream)
    for i in range(12):
        a=i*pi/6
        box(.712*r*sin(a),d+.148,z+.712*r*cos(a),(.057 if i%3==0 else .035)*r,.038,(.18 if i%3==0 else .105)*r,ink,.012,a)
    for a,l in [(-.92,.48),(.91,.64)]:
        line(0,d+.19,z,l*r*sin(a),z+l*r*cos(a),.078*r,ink)
    disc(0,d+.225,z,.095*r,.072,cap)
dial(.11,0,1.07,mint,teal,pink)
export('wall_clock',-2.92)

# Arched walnut case, brass pendulum in a recessed cabinet
box(0,.18,-.13,1.38,.36,3.38,oak)
box(0,.375,-.31,1.03,.06,1.55,dark)
box(0,.413,-.31,.88,.04,1.45,'815044')
box(0,.47,-.14,.061,.08,1.18,gold)
disc(0,.53,-.64,.236,.12,edge)
disc(0,.60,-.64,.214,.09,gold)
disc(-.065,.65,-.57,.064,.012,cream)
for s in (-1,1):
    box(s*.598,.42,-.12,.164,.31,3.27,honey)
    box(s*.598,.583,-.315,.056,.022,1.35,oak)
    for z in (-1,.38,.685,1.48):
        box(s*.598,.47,z,.225,.31,.147,oak)
    box(s*.59,.31,-1.815,.285,.62,.246,edge)
box(0,.408,-1.48,.97,.14,.344,edge)
box(0,.49,-1.48,.84,.06,.237,oak)
for z in (-1.74,-1.171,.54,1.61):
    box(0,.314,z,1.58,.67,.142,edge)
    box(0,.34,z+.045,1.615,.7,.114,honey)
disc(0,.31,1.33,.676,.60,edge)
disc(0,.32,1.33,.61,.62,honey)
dial(.64,1.142,.52,oak,dark,gold)
export('pendulum_clock',-.24)

# Interior frame with an open back and a single sheet of glass behind the muntins.
def window_plane(x,d,z,w,h,c,angle=0):
    b.ops.mesh.primitive_plane_add(size=1,location=(x,-d,z),rotation=(pi/2,angle,0))
    o=finish(c)
    o.scale=(w,h,1)

window_plane(0,.157,0,1.88,2.5,'A5DAEC')
for s in (-1,1):
    box(s*1.027,.075,0,.176,.15,2.82,edge)
    box(0,.075,s*1.335,1.88,.15,.15,edge)
    for v in (-1,1):
        x,z=s*.495,v*.646
        for shift,w in [(-.13,.19),(.082,.066)]:
            window_plane(x+shift,.165,z+.09,w,.96,'DDF7F8',.55)
    box(s*1.027,.2,0,.193,.235,2.83,honey,.042)
    box(0,.204,s*1.335,2.22,.244,.194,honey,.042)
    box(s*.92,.215,0,.046,.063,2.49,oak)
box(0,.212,0,.112,.126,2.5,honey)
box(0,.215,0,1.88,.135,.114,honey)
export('wood_window',2.56)

# Stacked wavy ice layers inside a translucent tumbler
def layer(z0,z1,r0,r1,c,w0=0,w1=0):
    verts=[]
    for z,r,w in ((z0,r0,w0),(z1,r1,w1)):
        for i in range(40):
            a=i*pi/20
            verts.append((r*cos(a),r*sin(a),z+w*sin(3*a+.4)))
    faces=[(i,(i+1)%40,(i+1)%40+40,i+40) for i in range(40)]
    faces.extend([tuple(reversed(range(40))),tuple(range(40,80))])
    mesh=b.data.meshes.new(c)
    mesh.from_pydata(verts,[],faces)
    o=b.data.objects.new(c,mesh)
    scene.collection.objects.link(o)
    b.context.view_layer.objects.active=o
    finish(c)
layer(0,.326,.10,.143,'B1ECFF')
layer(.018,.114,.091,.104,'FFB13C',0,.012)
layer(.114,.209,.104,.117,'FC618B',.012,.012)
layer(.209,.328,.117,.132,'46CEDC',.012)
for r,z,c in [(.128,.314,'65DBDF'),(.143,.32,'B1ECFF')]:
    b.ops.mesh.primitive_uv_sphere_add(segments=32,ring_count=16,radius=r,location=(0,0,z))
    o=finish(c)
    o.scale.z=.83
for z,r,t,c in [(.322,.146,.011,'ACDCEB'),(.336,.146,.006,'EEF9FF'),(.014,.101,.005,'ACDCEB'),(.433,.044,.006,'A1D9E7')]:
    b.ops.mesh.primitive_torus_add(major_radius=r,minor_radius=t,location=(0,0,z))
    finish(c)
for i in range(10):
    b.ops.mesh.primitive_cylinder_add(vertices=20,radius=.017,depth=.029,location=(.008+i*.006,0,.36+i*.027),rotation=(0,.219,0))
    finish(cream if i%2 else pink)
export('slush_cup',5.23,5.35)
scene.objects['slush_cup'].location.z=.38

scene.world=b.data.worlds.new('Studio')
scene.world.color=(.68,.62,.57)
def aim(o,target):
    o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
b.ops.object.camera_add(location=(6,-25,9))
scene.camera=b.context.object
aim(scene.camera,(0,0,1.94))
scene.camera.data.type='ORTHO'
scene.camera.data.ortho_scale=13.95
for pos,power in [((-4,-6,9),950),((5,-4,6),430),((0,4,8),800)]:
    b.ops.object.light_add(type='AREA',location=pos)
    light=b.context.object
    light.data.energy=power
    light.data.size=6
    aim(light,(0,0,2))
b.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.01))
finish('FCEEDC')
scene.view_settings.view_transform='Khronos PBR Neutral'
scene.render.engine='CYCLES'
scene.cycles.samples=12
scene.cycles.use_denoising=True
scene.render.resolution_x=1500
scene.render.resolution_y=610
scene.render.filepath=str(root/'outputs/wall_decor.png')
b.ops.wm.save_as_mainfile(filepath=str(root/'outputs/wall_decor.blend'))
b.ops.render.render(write_still=True)
