import bpy as b, os, math, random
from mathutils import Vector
s=b.context.scene
b.context.preferences.filepaths.save_version=0
for o in s.objects:
 if o.type=='LIGHT' or o.name=='Ground':o.hide_render=True;o.hide_set(True)
def group(name):
 global coll
 coll=b.data.collections.new(name);s.collection.children.link(coll)
def mat(name,h,glow=0):
 a=b.data.materials.new(name);a.use_nodes=True
 a.diffuse_color=tuple(((int(h[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4))+(1,)
 p=next(n for n in a.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
 p.inputs[0].default_value=a.diffuse_color
 if glow:
  p.inputs['Emission Color'].default_value=a.diffuse_color;p.inputs['Emission Strength'].default_value=glow
 return a
def finish(o,n,a):
 for c in list(o.users_collection):c.objects.unlink(o)
 coll.objects.link(o);o.name=n;o.data.materials.append(a);o.data.shade_smooth()
 return o
def box(n,a,x,y,z,w,d,h,r=.018):
 b.ops.mesh.primitive_cube_add(size=1,location=(x,y,z))
 o=finish(b.context.object,n,a);o.dimensions=w,d,h
 b.ops.object.transform_apply(location=False,rotation=False,scale=True)
 mod=o.modifiers.new('Roundover','BEVEL');mod.width=r;mod.segments=4;mod.harden_normals=True
 o.modifiers.new('Normals','WEIGHTED_NORMAL')
 return o
wood=mat('Cherry','A05D3C');edge=mat('Maple','CA8450');dark=mat('Walnut','76442E')
cream=mat('Vanilla','FFE8BC')
planks=[mat('Oak '+str(i),c) for i,c in enumerate(['E5AA6A','DFA264','EAB67B','E6A66A','E4AC72'])]
group('07 | Oak floor')
box('Foundation',dark,-.11,.11,-.23,21.9,21.9,.32,.09)
box('Inlay',edge,-.11,.11,-.185,21.92,21.92,.055,.025)
box('Floor bed',wood,0,0,-.081,21.6,21.6,.04)
random.seed(4)
for j in range(48):
 x=-10.8
 while x<10.79:
  w=min(10.8-x,2.4 if x>-10.8 else [.8,2.4,1.6][j%3])
  box('Board',random.choice(planks),x+w/2,-10.575+.45*j,-.041,w-.009,.442,.082,.011)
  x+=w
for side in [0,1]:
 group(['08 | Left wall','09 | Back wall'][side])
 def wall(n,a,u,v,z,w,d,h,r=.018):
  return box(n,a,*((u,10.8-v,z,w,d,h) if side else (-10.8+v,u,z,d,w,h)),r)
 wall('Plaster',cream,0,-.116,3,21.6,.232,6)
 wall('Top rail',edge,0,-.11,6.02,21.68,.334,.16,.035)
 wall('Skirting',wood,0,.04,.155,21.6,.105,.31)
 wall('Skirting trim',edge,0,.055,.34,21.6,.15,.07)
 wall('End post',wood,-10.75,-.082,3,.158,.35,6.05,.035)
box('Corner',wood,-10.817,10.817,3.05,.43,.43,6.12,.04)
group('12 | Room lighting')
box('Backdrop',mat('Sage','A5C9C4'),0,0,-.471,200,200,.15)
def aim(o,t):o.rotation_euler=(Vector(t)-o.location).to_track_quat('-Z','Y').to_euler()
for loc,power,size,color in [((-2,-4,8),1000,5,(1,.85,.68)),((5,-3,6),750,5,(.83,.92,1)),((-2,2,7),600,4,(1,.92,.8))]:
 b.ops.object.light_add(type='AREA',location=Vector(loc)*2.7)
 a=b.context.object;a.data.energy=power*7.29;a.data.size=size*2.7;a.data.color=color;aim(a,(0,0,1))
b.ops.object.camera_add(location=(30,-30,26.85))
cam=b.context.object;cam.name='Room | Isometric';s.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=33.5
aim(cam,(0,0,2.55))
s.render.resolution_x=1600;s.render.resolution_y=1216;s.cycles.samples=12
base=os.path.abspath('outputs/Raccoon_Shop_Large')
s.render.filepath='//Raccoon_Shop_Large.png'
b.ops.object.select_all(action='DESELECT')
b.ops.wm.save_as_mainfile(filepath=base+'.blend')
s.render.filepath=base+'.png'
b.ops.render.render(write_still=True)
