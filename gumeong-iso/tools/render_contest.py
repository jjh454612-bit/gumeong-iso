"""Blender -b -P tools/render_contest.py. Orthographic, transparent stationery sprites."""
import bpy as b
from math import pi, sin, cos
from pathlib import Path
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.engine='CYCLES'
s.cycles.samples=4
s.render.film_transparent=True
s.render.image_settings.color_mode='RGBA'
s.view_settings.view_transform='Standard'
b.ops.object.camera_add(location=(0,0,10))
s.camera=b.context.object
s.camera.data.type='ORTHO'
s.camera.data.clip_end=1000
def color(code):
    return [((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(code)]+[1]
def begin(w,h):
    global W,H,z
    W,H,z=w,h,0
    for ob in list(s.objects):
        if ob.type!='CAMERA': b.data.objects.remove(ob,do_unlink=True)
    s.camera.data.ortho_scale=max(w,h)
    s.render.resolution_x=w*3
    s.render.resolution_y=h*3
def polygon(points,c,grain=None):
    global z
    z+=.04
    mesh=b.data.meshes.new('cut')
    mesh.from_pydata([(x-W/2,H/2-y,z) for x,y in points],[],[list(range(len(points)))])
    ob=b.data.objects.new('ink',mesh)
    s.collection.objects.link(ob)
    m=b.data.materials.new(c)
    mesh.materials.append(m)
    m.use_nodes=True
    t=m.node_tree
    em=t.nodes.new('ShaderNodeEmission')
    em.inputs[0].default_value=color(c)
    t.links.new(em.outputs[0],t.nodes['Material Output'].inputs[0])
    if grain:
        noise=t.nodes.new('ShaderNodeTexNoise')
        noise.inputs['Scale'].default_value=330
        noise.inputs['Detail'].default_value=2
        ramp=t.nodes.new('ShaderNodeValToRGB')
        for i,code in enumerate([grain,c]):
            ramp.color_ramp.elements[i].color=color(code)
            ramp.color_ramp.elements[i].position=.22+.51*i
        t.links.new(noise.outputs[0],ramp.inputs[0])
        t.links.new(ramp.outputs[0],em.inputs[0])
def rect(x,y,w,h,r,c,grain=None):
    pts=[]
    for i,(a,d) in enumerate([(x+w-r,y+h-r),(x+r,y+h-r),(x+r,y+r),(x+w-r,y+r)]):
        for j in range(10):
            angle=(i+j/9)*pi/2
            pts.append((a+r*cos(angle),d+r*sin(angle)))
    polygon(pts,c,grain)
def render(name):
    s.render.filepath=str(Path('art/blender_ui/contest_'+name+'.png').resolve())
    b.ops.render.render(write_still=True)
begin(328,468)
rect(3,5,324,462,9,'855133')
rect(2,2,324,462,9,'dba768')
rect(1,1,324,460,8,'fffdf0','f5dfb8')
rect(10,10,306,442,4,'c59461')
rect(11,11,304,440,3,'fffef3','efdcbb')
for y in (84,87,368):
    rect(23,y,280,1,.4,'c49163')
for x in (27,299):
    for y in (25,437):
        polygon([(x-5,y),(x,y+5),(x+5,y),(x,y-5)],'cc9358')
render('paper')
begin(56,56)
def dot(x,y,w,h,c):
    polygon([(x+w*cos(i*pi/40),y+h*sin(i*pi/40)) for i in range(80)],c,'d8654b' if c=='af3826' else None)
for r,c in [(27,'af3826'),(24.5,'ffefd4'),(22.8,'af3826'),(22,'ffefd4')]:
    dot(28,28,r,r,c)
for x,y in [(15,24),(23,17),(33,17),(41,24)]: dot(x,y,3.6,4.6,'af3826')
for x,y in [(28,31),(23,36),(33,36)]: dot(x,y,6.8,6.5,'af3826')
render('seal')
for name,edge,base,light in [('gold','a05b25','ffbf43','ffe890'),('plain','ab8055','f1daba','fff8e5'),('mint','27655b','8fd6b6','dcffda')]:
    begin(132,46)
    rect(1,1,130,44,13,edge)
    rect(2,2,128,39,12,light)
    rect(3,5,126,36,11,base,light)
    render(name)
for checked in (False,True):
    begin(26,26)
    rect(1,1,24,24,6,'967856')
    rect(2.5,2.5,21,21,5,'fff9e9')
    if checked: polygon([(4,13),(7,10),(11,14),(20,4),(23,7),(11,21)],'217466')
    render('yes' if checked else 'no')
