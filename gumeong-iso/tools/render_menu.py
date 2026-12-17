"""From the project root run Blender -b -P tools/render_menu.py, then
python tools/menu_stickers.py with Pillow to finish the HUD borders.
"""
from pathlib import Path
import bpy as b, math as m
from mathutils import Vector
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.engine='CYCLES'
s.cycles.samples=16
s.cycles.use_denoising=True
s.render.resolution_x=s.render.resolution_y=384
s.render.resolution_percentage=100
s.render.film_transparent=True
s.view_settings.view_transform='Standard'
s.world=b.data.worlds.new('sky')
s.world.color=(.52,.53,.65)
def aim(o):
 o.rotation_euler=(-o.location).to_track_quat('-Z','Y').to_euler()
b.ops.object.camera_add(location=(-5,-10,4))
cam=s.camera=b.context.object
cam.data.type='ORTHO'
cam.data.ortho_scale=5.8
aim(cam)
for p,w in [((-4,-4,7),750),((3,3,4),550),((1,-6,-1),110)]:
 b.ops.object.light_add(type='AREA',location=p)
 l=b.context.object;l.data.energy=w;l.data.shape='DISK';l.data.size=4;aim(l)
gold='ffa307';mint='12b997';ink='322734';cream='fff4d9';steel='76889d'
out = Path.cwd()/'.godot'/'menu_renders'
out.mkdir(parents=True, exist_ok=True)
cam.location=(-3,-12,3.6)
aim(cam)
materials = {}
red, sky, brown = 'fa5451','81b7ea','703b24'

def finish(c, bevel=0):
    o=b.context.object
    if c not in materials:
        mat=materials[c]=b.data.materials.new(c)
        mat.use_nodes=True
        mat.diffuse_color=[(v/255)**2.2 for v in bytes.fromhex(c)]+[1]
        shader=mat.node_tree.nodes['Principled BSDF']
        shader.inputs['Base Color'].default_value=mat.diffuse_color
        shader.inputs['Roughness'].default_value=.42
    o.data.materials.append(materials[c])
    for f in o.data.polygons:
        f.use_smooth=True
    if bevel:
        mod=o.modifiers.new('Round','BEVEL')
        mod.width,mod.segments=bevel,6
        o.modifiers.new('Normals','WEIGHTED_NORMAL')
    return o

def box(p,d,c,r=.09,a=0):
    b.ops.mesh.primitive_cube_add(size=1,location=p)
    o=b.context.object
    o.scale=d
    b.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.rotation_euler.y=a
    return finish(c,r)

def ball(p,d,c,a=0):
    b.ops.mesh.primitive_uv_sphere_add(segments=48,ring_count=32,location=p)
    o=finish(c)
    o.scale=d
    o.rotation_euler.y=a
    return o

def disc(p,r,h,c,front=False,edge=.07,top=None):
    b.ops.mesh.primitive_cone_add(vertices=64,radius1=r,radius2=r if top is None else top,
        depth=h,location=p,rotation=(m.pi/2 if front else 0,0,0))
    return finish(c,edge)

def render(name):
    s.render.filepath=str(out/('menu_'+name+'.png'))
    b.ops.render.render(write_still=True)
    for o in list(s.objects):
        if o.type=='MESH':
            b.data.objects.remove(o,do_unlink=True)

# Research flask with a stepped porcelain neck and floating drops.
disc((0,0,-.74),1.55,1.45,mint,edge=.23,top=.85)
disc((0,0,.32),.89,.71,'c4e8f6',edge=.09,top=.53)
disc((0,0,.88),.54,.72,'c4e8f6')
disc((0,0,1.27),.76,.32,cream,edge=.13)
disc((0,0,1.43),.47,.04,'21536a',edge=.015)
for x,y,z,r in [(-.92,0,1.78,.22),(-1.27,0,1.1,.14),(.94,0,1.65,.3)]:
    ball((x,y,z),(r,)*3,gold)
for x,y,z,r in [(-.64,-1.03,-.78,.21),(-.22,-1.04,-.41,.13),(.45,-1.21,-.97,.16)]:
    ball((x,y,z),(r,)*3,cream)
render('research')

# Raised star on a coral review bubble.
box((0,0,.1),(3.66,.91,2.72),red,.44)
box((-.92,0,-1.04),(.93,.65,1.18),red,.2,.52)
pts=[]
for i in range(10):
    a=i*m.pi/5+.11
    r=1.34 if i%2==0 else .72
    pts.append((r*m.sin(a),.14+r*m.cos(a)))
mesh=b.data.meshes.new('Star')
mesh.from_pydata([(x,y,z) for y in (-.37,-.92) for x,z in pts],[],
    [tuple(range(10)),tuple(reversed(range(10,20)))]+[(i,i+10,(i+1)%10+10,(i+1)%10) for i in range(10)])
star=b.data.objects.new('Star',mesh)
s.collection.objects.link(star)
b.context.view_layer.objects.active=star
finish('ffbc0e',.14)
render('rating')

# Keep the tabby guest and the uniformed bear recognizable.
for staff in (False,True):
    fur=cream if staff else 'ffae4b'
    box((0,0,0),(3.22,1.98,2.65),fur,.94)
    for side in (-1,1):
        x=side*1.18
        ball((x,0,1.01),(.53,.48,.67),fur,side*.36)
        ball((x,-.37,1.07),(.31,.19,.4),'ff8070',side*.36)
        ball((side*.62,-1,.03),(.145,.1,.235),ink)
        ball((side*.96,-.96,-.36),(.245,.085,.116),'fa7157')
        box((side*.15,-1.037,-.49),(.42,.12,.115),brown,.055,side*.54)
    ball((0,-1.07,-.32),(.18,.12,.14),brown)
    if staff:
        box((0,-.36,1.04),(2.82,1.55,1.03),mint,.48)
        box((0,-1.06,.72),(3.11,1.15,.28),mint,.135)
        disc((0,-1.13,1.18),.3,.14,gold,True)
        disc((1.25,-1.26,-.87),.81,.37,'16ad66',True,.15)
        for a in (0,m.pi/2):
            box((1.25,-1.49-.01*a,-.87),(.29,.17,1.11),cream,.08,a)
    else:
        for i in (-1,0,1):
            ball((i*.41,-.9,.94),(.13,.11,.47 if not i else .33),'c26221',i*.15)
    render('staff' if staff else 'guest')

# Spiral ledger with a three-bar sales chart.
box((0,0,0),(2.99,.69,3.33),'21638e',.21)
box((0,-.32,0),(2.7,.33,3.05),cream,.15)
for x in (-.84,0,.84):
    box((x,-.24,1.49),(.29,.92,.68),gold,.14)
for i,c in enumerate((sky,mint,red)):
    h=.73+i*.46
    box(((i-1)*.69,-.54,-.99+h/2),(.53,.29,h),c,.115)
render('record')

disc((0,0,0),1.49,.81,steel,True,.14)
for i in range(8):
    a=i*m.pi/4+.16
    box((1.58*m.sin(a),0,1.58*m.cos(a)),(.72,.78,.86),steel,.14,a)
disc((0,-.41,0),1.19,.19,'adc6da',True)
disc((0,-.54,0),.87,.18,ink,True)
disc((0,-.67,0),.62,.28,gold,True,.12)
render('setting')

disc((0,0,-.93),.85,1.4,red,edge=.14,top=1.15)
disc((0,0,-.3),1.28,.44,'ff7943',edge=.14)
disc((0,0,-.09),1.03,.08,brown,edge=.035)
box((0,0,.43),(.2,.2,1.14),'238957')
for x,z,a,r,c in [(-.74,.72,-.95,1.03,mint),(.61,1.04,.68,1.16,'81cc33')]:
    ball((x,0,z),(.55,.36,r),c,a)
    ball((x*.8,-.32,z-.16),(.07,.07,r*.55),'358b40',a)
for i in (-1,1):
    ball((i*.17,-1,-.92),(.23,.13,.41),cream,i*.72)
render('decor')

# HUD menu. Keep the raised bars parallel at the small display size.
cam.location=(-2,-12,2)
aim(cam)
box((0,0,0),(4,1.12,3.78),'088577',.54)
box((0,-.19,.06),(3.96,1.02,3.7),mint,.49)
for z in (-.82,0,.82):
    box((0,-.78,z+.06),(2.76,.45,.46),cream,.215)
render('hud')
