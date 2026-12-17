"""Run from project root with Blender -b -P tools/render_recruit.py."""
import bpy as b
from math import radians
from pathlib import Path


b.ops.wm.read_factory_settings(use_empty=True)
s = b.context.scene
s.render.engine = 'CYCLES'
s.cycles.samples = 16
s.cycles.use_denoising = True
s.render.film_transparent = True
s.render.resolution_x, s.render.resolution_y = 840, 420
s.view_settings.view_transform = 'Standard'
s.world = b.data.worlds.new('Fill')
s.world.color = (.73,.73,.73)
b.ops.object.camera_add(location=(0,-5,20))
cam = s.camera = b.context.object
cam.rotation_euler = (-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type = 'ORTHO'
cam.data.ortho_scale = 10
b.ops.object.light_add(type='AREA',location=(-4,5,9))
light = b.context.object
light.data.energy, light.data.size = 880, 5
light.rotation_euler = (-light.location).to_track_quat('-Z','Y').to_euler()
cream,navy,mint,red,gold,blue = 'fff8df','34415c','46c7aa','fc5865','ffbd33','73acfa'
materials = {}

def finish(p,c):
    o = b.context.object
    o.parent = p
    if c not in materials:
        m = materials[c] = b.data.materials.new(c)
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = [(v/255)**2.2 for v in bytes.fromhex(c)]+[1]
    o.data.materials.append(materials[c])
    return o

def group(x,y,z,a):
    b.ops.object.empty_add(location=(x,y,z),rotation=(0,0,radians(a)))
    return b.context.object

def box(p,c,x,y,z,w,h,d=.1,r=.05,a=0):
    b.ops.mesh.primitive_cube_add(location=(x,y,z))
    o = finish(p,c)
    o.dimensions = w,h,d
    b.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.rotation_euler.z = radians(a)
    mod = o.modifiers.new('Soft edges','BEVEL')
    mod.width,mod.segments = r,5
    o.modifiers.new('Normals','WEIGHTED_NORMAL')
    return o

def dot(p,c,x,y,z,r):
    b.ops.mesh.primitive_uv_sphere_add(radius=r,location=(x,y,z))
    finish(p,c).scale.z = .55
    b.ops.object.shade_smooth()

def profile(p,x,y,z,k,c):
    dot(p,c,x,y+.23*k,z,.31*k)
    dot(p,c,x-.27*k,y+.48*k,z,.13*k)
    dot(p,c,x+.27*k,y+.48*k,z,.13*k)
    box(p,c,x,y-.29*k,z,.94*k,.39*k,.22,.11)

def render(name):
    for x,y,k in [(-3,1,.22),(2.86,1.42,.15),(3.25,-.6,.24),(-3.36,-.57,.12)]:
        for a in (0,90):
            box(None,gold,x,y,.6,k*.52,k*2,.11,.055,a)
    s.render.filepath = str(Path.cwd()/'art'/'blender_ui'/('recruit_'+name+'.png'))
    b.ops.render.render(write_still=True)
    for o in list(s.objects):
        if o.type in ('MESH','EMPTY'): b.data.objects.remove(o,do_unlink=True)

for i,c in enumerate([mint,gold,cream]):
    p = group(-1.08+.42*i,-.18,.2*i,29-i*17)
    box(p,c,0,0,0,2.25,3.36,.16,.08)
    box(p,red,0,1.21,.1,1.77,.44)
    for x in (-.58,0,.58): box(p,cream,x,1.21,.17,.41,.12)
    profile(p,0,0,.13,1.25,mint)
    for j in range(2): box(p,navy,0,-.98-j*.27,.1,1.54-j*.5,.1)
p = group(1.34,-.35,1,24)
box(p,navy,-.42,-.63,0,.45,1.35,.43,.12,12)
for x,l,r,t,c in [(-.64,.74,.43,.43,red),(.28,1.2,.4,.94,cream),(.91,.21,1,1,red),(1.03,.04,.8,.8,navy)]:
    b.ops.mesh.primitive_cone_add(vertices=64,radius1=r,radius2=t,depth=l,location=(x,0,0),rotation=(0,radians(90),0))
    o = finish(p,c)
    m = o.modifiers.new('Rim','BEVEL')
    m.width,m.segments = .065,4
render('flyer')

p = group(-.32,-.1,0,-13)
box(p,navy,0,0,0,2.34,4.06,.42,.2)
box(p,cream,0,0,.21,2.08,3.74,.14,.07)
box(p,navy,0,1.68,.29,.6,.14)
box(p,blue,0,.31,.29,1.81,1.86)
profile(p,0,.26,.4,1.4,cream)
for j in range(3): box(p,mint,-.15,-.92-.27*j,.3,1.42-.21*j,.14)
for x,y,a in [(1.42,.54,-9),(-1.81,-.89,12)]:
    q = group(x,y,.83,a)
    box(q,red,0,0,0,1.58,1.2,.45,.22)
    box(q,red,-.39,-.51,0,.41,.41,.29,.08,45)
    for sign in (-1,1): dot(q,cream,.17*sign,.12,.23,.24)
    box(q,cream,0,-.04,.25,.53,.53,.15,.07,45)
render('social')

p = group(-.24,0,0,6)
box(p,navy,0,.52,0,4.56,2.86,.34,.16)
box(p,cream,0,.52,.17,4.23,2.52)
box(p,mint,0,1.51,.24,4.23,.55)
for i,c in enumerate([red,gold,cream]): dot(p,c,-1.85+i*.26,1.51,.32,.086)
profile(p,-1.08,.23,.29,1.43,blue)
for j in range(3): box(p,navy,.91,.74-.42*j,.25,1.82-.2*j,.16)
box(p,'92a6ca',0,-1.45,.14,4.9,1.22,.25,.12)
for i in range(10):
    for j in range(2): box(p,navy,-1.89+i*.42,-1.14-.32*j,.3,.35,.24)
box(p,navy,0,-1.8,.3,1.72,.22)
q = group(1.55,.06,.82,42)
box(q,red,0,-1.45,0,.43,1.44,.39,.16)
b.ops.mesh.primitive_torus_add(location=(0,0,0),major_radius=.92,minor_radius=.15)
finish(q,gold)
b.ops.object.shade_smooth()
render('web')
