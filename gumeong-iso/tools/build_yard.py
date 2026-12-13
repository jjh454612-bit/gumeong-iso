"""Run from project root with Blender -b -P tools/build_yard.py."""
import sys
import bpy as b
from math import sin, cos, pi, tau
from mathutils import Vector
from pathlib import Path
from random import Random

b.ops.wm.read_factory_settings(use_empty=True)
root = Path(__file__).resolve().parents[1]
out = root / 'outputs/yard'
scene = b.context.scene
rng = Random(48)
assets = {}
parts = []
mesh = b.ops.mesh

def paint(color, bevel=0):
    o = b.context.object
    mat = b.data.materials.get(color)
    if not mat:
        mat = b.data.materials.new(color)
        mat.diffuse_color = [((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(color)] + [1]
        mat.roughness = .72
        mat.use_nodes = True
        shader = mat.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = mat.diffuse_color
        shader.inputs["Roughness"].default_value = .72
    o.data.materials.append(mat)
    if bevel:
        mod = o.modifiers.new('Edge', 'BEVEL')
        mod.width, mod.segments = bevel, 2
        b.ops.object.modifier_apply(modifier=mod.name)
    parts.append(o)
    return o

def box(p, size, color, bevel=.03, rot=(0,0,0)):
    mesh.primitive_cube_add(size=1, location=p, rotation=rot)
    o = b.context.object
    o.dimensions = size
    b.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return paint(color,bevel)

def rod(a, end, r, color, tip=None, n=12):
    d = Vector(end)-Vector(a)
    mesh.primitive_cone_add(vertices=n, radius1=r, radius2=r if tip is None else tip,
                            depth=d.length, location=Vector(a)+d/2,
                            rotation=d.to_track_quat('Z','Y').to_euler())
    return paint(color)

def post(z,h,r,c,tip=None,x=0,y=0,n=24):
    return rod((x,y,z),(x,y,z+h),r,c,tip,n)

def oval(p,s,c):
    mesh.primitive_ico_sphere_add(subdivisions=2,radius=1,location=p)
    o=paint(c)
    o.scale=s
    return o

def finish(name,x,y,angle=0):
    b.ops.object.select_all(action='DESELECT')
    for o in parts: o.select_set(True)
    b.context.view_layer.objects.active=parts[0]
    if len(parts)>1: b.ops.object.join()
    b.ops.object.transform_apply(location=True,rotation=True,scale=True)
    o=b.context.object
    o.name=o.data.name=name
    o.location=(x,y,0)
    o.rotation_euler.z=angle
    assets[name]=o
    parts.clear()

def copy(name,x,y,s=1,a=0):
    o=assets[name].copy()
    scene.collection.objects.link(o)
    o.location=(x,y,0)
    o.scale=(s,)*3
    o.rotation_euler.z=a
    return o

cream,gold,wood,dark,ink='FFF0D8','FFC254','C77A42','85452D','283D42'
blue,navy='458BD6','305898'
# Blender -Y maps to Godot +Z. Keep the ground in one weather-overlay mesh.
def strip(start,end,color,top=-.01):
    box((0,-(start+end)/2,(top-.43)/2),(160,end-start,top+.43),color,0)

strip(-80,10.8,'A6CB70')
strip(10.8,16.7,'B5A998')
for row in range(3):
    for i in range(64):
        box(((i-31.5)*2.5,-10.8-(row+.5)*5.9/3,-.052),
            (2.455,5.9/3-.045,.1),('E6D7BE','EADCC5','E5D6C0')[(i*7+row)%3],0)
strip(16.7,17.1,'F8EBD4',0)
strip(17.1,26.4,'596373')
for z in (17.43,26.07):
    box((0,-z,-.01),(160,.115,.016),'FAF1DD',0)
for i in range(-15,16):
    box((5.2*i,-21.75,-.01),(2.85,.18,.016),'FFCF62',0)
strip(26.4,80,'A6CB70')
finish('Lawn',0,0)

# Two hinged chalk faces with a little striped awning and a chalk paw.
for side in (-1,1):
    t=-side*.245
    def board(x,z,d,w,h,depth,c,bev=.02):
        box((x,side*.68+side*d*cos(t)-z*sin(-t),z*cos(t)+side*d*sin(t)),
            (w,depth,h),c,bev,(-t,0,0))
    for x in (-.97,.97): board(x,1.35,0,.19,2.74,.18,wood)
    for z in (.58,2.58): board(0,z,0,1.9,.18,.16,wood)
    board(0,1.58,0,1.8,1.94,.11,ink)
    for i in range(7): board((i-3)*.24,2.32,.075,.24,.24,.045,cream if i%2 else 'ED7050')
    for x,z,r in [(0,1.43,.24),(-.32,1.65,.095),(-.12,1.84,.11),(.12,1.84,.11),(.32,1.65,.095)]:
        oval((x,side*(.759-z*.25),z),(r,.052,r*.93),cream)
    for z,w in [(1,.98),(.84,.64)]: board(0,z,.07,w,.044,.03,gold,.01)
for x in (-.97,.97): rod((x,-.43,1),(x,.43,1),.036,dark)
rod((-1.1,0,2.56),(1.1,0,2.56),.083,gold)
finish('SandwichBoard',-3.08,-11.92,.32)

for z,w,h,c in [(.012,3,1.61,dark),(.036,2.84,1.46,'F6C374'),(.055,2.68,1.30,'B95632')]:
    box((0,0,z),(w,h,.032),c,.014)
for i in range(-9,10):
    box((i*.137,0,.076),(.072,1.14,.019),'D67743',.008)
finish('Doormat',0,-11.72)

for i in (-1,1):
    for j in (-1,1):
        box((i*2.38,j*1.52,.56),(.44,.44,1.12),dark,.05)
        box((i*2.38,j*1.52,.17),(.46,.46,.14),wood)
    box((0,i*1.55,.92),(5.27,.24,.46),wood)
    box((i*2.46,0,.92),(.24,3.28,.46),wood)
for j in range(9):
    y=(j-4)*.435
    box((0,y,1.23),(5.7,.426,.22),['DE9654','E9A660','E29C57'][j%3],.038)
    for x in (-2.38,2.38): post(1.34,.009,.049,dark,x=x,y=y,n=8)
finish('Platform',13.35,-7.15,pi/2)

red='DF4835'
box((0,0,.115),(1.42,1.27,.23),'943731',.08)
post(.21,.66,.32,red)
box((0,0,1.71),(1.72,1.33,1.92),red,.09)
rod((0,-.668,2.56),(0,.668,2.56),.852,red,n=32)
box((0,-.683,1.49),(1.28,.08,1.1),'A6342C')
box((0,-.74,1.49),(1.19,.07,1.01),'F35A40')
box((0,-.79,1.51),(.77,.04,.49),cream)
for i in (-1,1): rod((i*.367,-.819,1.7),(0,-.819,1.46),.025,red)
box((0,-.688,2.47),(1.26,.08,.32),'662E2C')
box((0,-.785,2.73),(1.48,.38,.145),'FF8054',.045)
rod((0,-.66,2.94),(0,-.716,2.94),.064,gold)
finish('Mailbox',11.98,-11.83,.34)

metal='284D50'
post(0,7.78,.16,metal,.108)
for z,h,r,c in [(0,.17,.53,ink),(.17,.22,.44,metal),(.38,1.1,.29,metal),(1.43,.14,.34,ink),
                (1.59,.07,.23,gold),(6.41,.14,.23,ink),(7.54,.14,.2,gold)]:
    post(z,h,r,c)
oval((0,0,7.85),(.21,.21,.26),metal)
last=(0,0,6.85)
for i in range(13):
    p=(-.94+.94*cos(i*pi/12),0,6.85+.94*sin(i*pi/12))
    if i: rod(last,p,.089,metal)
    last=p
for z,h,r,t,c in [(5.23,.17,.11,.38,metal),(5.4,1.02,.36,.59,'FFE39A'),
                   (6.42,.1,.73,.73,ink),(6.52,.43,.73,.12,metal)]:
    post(z,h,r,c,t,-1.88,n=6)
for i in range(6):
    a=i*pi/3
    rod((-1.88+.36*sin(a),.36*cos(a),5.4),(-1.88+.59*sin(a),.59*cos(a),6.44),.046,ink)
oval((-1.88,0,5.18),(.13,.13,.17),gold)
finish('Streetlamp',-11.93,-10.4,.45)
copy('Streetlamp',16.8,-9.65,1,2.6)

# A solid scalloped canopy. Each panel follows the same curved radial profile.
for i in range(12):
    verts=[]
    for r,z in [(.025,5.65),(1.54,5.39),(2.79,4.82),(3.14,4.38),(3.14,4.09)]:
        for j in range(5):
            a=(i+j/4)*tau/12
            verts.append((r*cos(a),r*sin(a),z-(.135 if z<4.1 else 0)*sin(j*pi/4)))
    data=b.data.meshes.new('Panel')
    data.from_pydata(verts,[],[(k,k+5,k+6,k+1) for k in range(20) if k%5!=4])
    o=b.data.objects.new('Panel',data)
    scene.collection.objects.link(o)
    b.context.view_layer.objects.active=o
    paint(blue if i%2 else 'FFFAE8')
    mod=o.modifiers.new('Canvas','SOLIDIFY')
    mod.thickness=.036
    b.ops.object.modifier_apply(modifier=mod.name)
post(0,.16,.73,navy)
post(.14,5.52,.087,cream)
post(5.61,.16,.2,navy,.12)
post(1.39,.16,1.57,navy,n=40)
post(1.55,.09,1.54,blue,n=40)
for side in (-1,1):
    rod((side*.85,0,0),(-side*.87,0,1.41),.069,cream)
    rod((0,side*.85,0),(0,-side*.87,1.41),.069,cream)
    x=side*2.29
    box((x,0,1.01),(1.46,1.53,.21),blue,.095)
    for j in (-1,1):
        for k in (-1,1):
            rod((x+j*.64,k*.68,.01),(x+j*.52,k*.56,1),.085,navy)
        rod((x-side*.52,j*.7,1),(x-side*.52,j*.7,1.56),.071,blue)
        rod((x-side*.52,j*.7,1.56),(x+side*.77,j*.7,1.56),.08,blue)
    for k in range(-3,4):
        rod((x+side*.63,k*.22,1),(x+side*.91,k*.22,2.39-.027*k*k),.078,blue)
        if k<3: rod((x+side*.91,k*.22,2.39-.027*k*k),(x+side*.91,(k+1)*.22,2.39-.027*(k+1)**2),.11,blue)
finish('ParasolSet',15.15,-.15,.18)

def leaves(s,z):
    for i in range(8):
        a=i*tau/8
        oval((1.56*s*cos(a),1.56*s*sin(a),z+rng.uniform(-.3,.3)*s),
             (1.63*s,1.61*s,1.7*s),['559653','468950','659F47'][i%3])
    for i in range(5):
        a=i*tau/5+.3
        oval((1.1*s*cos(a),1.1*s*sin(a),z+1.34*s),(1.58*s,1.55*s,1.51*s),
             ['7DB748','70AB42','8FBE4E'][i%3])
    oval((0,0,z+2.43*s),(1.72*s,1.63*s,1.25*s),'9AC950')

post(0,5,.64,'915331',.37,n=10)
for i in range(5):
    a=i*tau/5
    rod((1.13*cos(a),1.13*sin(a),.09),(0,0,1.28),.14,dark,.44,n=8)
    rod((0,0,2.04),(1.73*cos(a),1.73*sin(a),4.53),.34,wood,.17,n=8)
leaves(1,5.39)
finish('Tree',-14.38,5)
copy('Tree',14.48,8.67,1.09,2)
copy('Tree',-14,-5,.84,1)
leaves(.48,.78)
finish('Bush',-12.84,-8)
for x,y,s in [(-14.61,-9,.77),(-13,1,1.1),(12.74,5,.84),(15,5.36,.72),(17.23,-6.6,.9),(17.73,-4.66,.64),(-13,9,1)]:
    copy('Bush',x,y,s,y)

post(0,.99,.54,'C5663E',.76)
post(.84,.25,.81,'EB8651')
post(1.08,.021,.7,'6B402B')
for i in range(8):
    a=i*tau/8
    o=oval((.56*cos(a),.56*sin(a),1.31),(.59,.224,.158),['488645','80AF38'][i%2])
    o.rotation_euler=(0,-.37,a)
for x,y,z,c in [(-.56,0,1.97,'FFB42D'),(.41,.29,2.18,'FF6882'),(.12,-.41,1.68,'F0433D')]:
    rod((0,0,1.08),(x,y,z),.05,'458143')
    for i in range(5):
        a=i*tau/5
        oval((x+.27*cos(a),y+.18*sin(a),z+.2*sin(a)),(.21,.17,.21),c)
    oval((x,y-.095,z+.09),(.18,.16,.18),'FFEB79')
finish('Flowerpot',-9.4,-11.83)
copy('Flowerpot',10.05,-11.83,.88,.36).name='RightPot'
copy('Flowerpot',12.14,-3.24,.94)

b.ops.object.select_all(action='SELECT')
b.ops.export_scene.gltf(filepath=str(root/'shop3d/models/yard.glb'),use_selection=True)
if '--model-only' in sys.argv:
    raise SystemExit(0)

scene.render.engine='CYCLES'
scene.cycles.samples=5
scene.cycles.use_denoising=True
scene.render.resolution_x=1400
scene.render.resolution_y=1000
scene.view_settings.view_transform='Standard'
scene.world=b.data.worlds.new('Day')
scene.world.color=(.84,.9,1.0)
b.ops.object.light_add(type='SUN',rotation=(.49,-.55,-.1))
sun=b.context.object
sun.data.energy=2
sun.data.angle=.2
b.ops.object.camera_add()
cam=b.context.object
scene.camera=cam
cam.data.type='ORTHO'
def frame(target,offset,width):
    cam.location=Vector(target)+Vector(offset)
    cam.rotation_euler=(-Vector(offset)).to_track_quat('-Z','Y').to_euler()
    cam.data.ortho_scale=width
    b.context.view_layer.update()
def render(name):
    scene.render.filepath=str(out/name)
    b.ops.render.render(write_still=True)
frame((0,-2,1),(24,-36,32),49)
b.ops.object.select_all(action='DESELECT')
for area in b.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.region_3d.view_perspective='CAMERA'
        area.spaces.active.shading.color_type='MATERIAL'
        area.spaces.active.overlay.show_overlays=False
b.context.preferences.filepaths.save_version=0
b.ops.wm.save_as_mainfile(filepath=str(out/'yard.blend'))

# Only the preview uses the existing shop and furniture.
for name,x,y in [('store',0,0),('models/counter',-7,0),('models/shelf',1,5),
                 ('models/shelf',6,0),('models/fridge',-6,9),('models/cat',-4,1)]:
    b.ops.import_scene.gltf(filepath=str(root/('shop3d/'+name+'.glb')))
    for o in b.context.selected_objects:
        if not o.parent: o.location+=Vector((x,y,0))
render('shop.png')
for o in scene.objects:
    if o.type=='MESH': o.hide_render=True
for name,x,y in [('Lawn',0,0),('Tree',-7,3),('Bush',-4,2),('Streetlamp',-.2,3),
                 ('ParasolSet',5.3,3),('SandwichBoard',-6,-3),('Doormat',-5,-5.25),
                 ('Mailbox',-2.8,-3),('Platform',2,-3),('Flowerpot',6.55,-3)]:
    o=assets[name]
    o.hide_render=False
    o.location=(x,y,0)
    o.rotation_euler.z=.07 if name=='Platform' else .34
frame((0,0,3.15),(8,-36,21),23.5)
render('props.png')


