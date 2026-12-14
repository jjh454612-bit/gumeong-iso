"""Blender -b -P tools/render_staff.py"""
import bpy as b
from math import pi
from pathlib import Path

b.ops.wm.read_factory_settings(use_empty=True)
s = b.context.scene
s.render.engine = 'CYCLES'
s.cycles.samples = 12
s.cycles.use_denoising = True
s.render.film_transparent = True
s.render.image_settings.color_mode = 'RGBA'
s.view_settings.view_transform = 'Standard'
s.view_settings.exposure = .53
s.world = b.data.worlds.new('Fill')
s.world.color = (.83, .83, .83)
b.ops.object.camera_add(location=(0,0,50))
cam = s.camera = b.context.object
cam.data.type = 'ORTHO'
cam.data.ortho_scale = 34
b.ops.object.light_add(type='SUN',rotation=(.45,-.35,0))
b.context.object.data.energy = 2.1
b.context.object.data.angle = .3

def slab(x,y,w,h,z,r,c):
    b.ops.mesh.primitive_cube_add(location=((x-170)/10,(115-y)/10,z))
    o=b.context.object
    o.dimensions=(w/10,h/10,2*r)
    b.ops.object.transform_apply(location=False,rotation=False,scale=True)
    bevel=o.modifiers.new('Round','BEVEL')
    bevel.width=r*.96
    bevel.segments=8
    m=b.data.materials.new(c)
    m.diffuse_color=tuple((n/255)**2.2 for n in bytes.fromhex(c))+(1,)
    m.use_nodes=True
    m.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value=m.diffuse_color
    o.data.materials.append(m)
    return o

slab(170,115,336,226,0,1.5,'B46938')
slab(170,113,332,222,.4,1.4,'FFCE76')
slab(170,112,322,211,.99,1,'FFF0CE')
slab(67,70,101,104,1.81,.48,'87CDCB')
for i in range(5):
    slab(145,29+26*i,40,22,1.95,.22,'FFFFFF')
for x in (25,315):
    slab(x,155,6,6,2,.26,'DE9244')
s.render.resolution_x,s.render.resolution_y=1020,690
s.render.resolution_percentage=100
s.render.filepath=str(Path('art/blender_ui/staff_card.png').resolve())
b.ops.render.render(write_still=True)
