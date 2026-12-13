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
def oval(n,a,x,y,z,w,d,h):
 b.ops.mesh.primitive_uv_sphere_add(segments=36,ring_count=20,location=(x,y,z))
 o=finish(b.context.object,n,a);o.scale=w,d,h
 return o
wood=mat('Cherry','A05D3C');edge=mat('Maple','CA8450');dark=mat('Walnut','76442E')
cream=mat('Vanilla','FFE8BC');mint=mat('Juniper','46847C');brass=mat('Brass','E6AD53')
ivory=mat('Linen','FFEFCC');sky=mat('Sky','8AD7EF',.8);cloud=mat('Cloud','F8FFF8',.8)
leaf=mat('Leaf','88B788',.35);leaf2=mat('Lime','B7D780',.35)
planks=[mat('Oak '+str(i),c) for i,c in enumerate(['E5AA6A','DFA264','EAB67B','E6A66A','E4AC72'])]
group('07 | Oak floor')
box('Foundation',dark,-.11,.11,-.23,7.5,7.5,.32,.09)
box('Inlay',edge,-.11,.11,-.185,7.52,7.52,.055,.025)
box('Floor bed',wood,0,0,-.081,7.2,7.2,.04)
random.seed(4)
for j in range(16):
 x=-3.6
 while x<3.59:
  w=min(3.6-x,2.4 if x>-3.6 else [.8,2.4,1.6][j%3])
  box('Board',random.choice(planks),x+w/2,-3.375+.45*j,-.041,w-.009,.442,.082,.011)
  x+=w
for side in [0,1]:
 group(['08 | Window wall','09 | Back wall'][side])
 def wall(n,a,u,v,z,w,d,h,r=.018):
  return box(n,a,*((u,3.6-v,z,w,d,h) if side else (-3.6+v,u,z,d,w,h)),r)
 if side:wall('Plaster',cream,0,-.116,2.15,7.2,.232,4.3)
 else:
  for u,w,z,h in [(-2.95,1.3,2.15,4.3),(2.15,2.9,2.15,4.3),(-.8,3,.79,1.58),(-.8,3,4.05,.5)]:
   wall('Plaster',cream,u,-.116,z,w,.232,h,.002)
 wall('Top rail',edge,0,-.11,4.32,7.28,.334,.132,.035)
 wall('Cornice',wood,0,.015,4.196,7.2,.09,.105)
 wall('Skirting',wood,0,.04,.127,7.2,.105,.254)
 wall('Wainscot',edge,0,.025,.62,7.2,.063,.82)
 for j in range(18):
  wall('Panel',planks[j%3],-3.4+j*.4,.057,.624,.393,.052,.79,.009)
 wall('Chair rail',wood,0,.071,1.05,7.2,.145,.113)
 wall('Cap',edge,0,.082,1.125,7.2,.177,.055)
 wall('End post',wood,-3.55,-.082,2.15,.158,.35,4.35,.035)
box('Corner',wood,-3.617,3.617,2.17,.43,.43,4.4,.04)
group('10 | Window')
box('Sky',sky,-3.81,-.8,2.69,.045,3.06,2.26)
for y,z in [(-1.56,3.21),(.14,3.47)]:
 for k in range(3):oval('Cloud',cloud,-3.76,y+.19*(k-1),z,.025,.22,.21 if k==1 else .12)
for k in range(10):
 oval('Tree crown',[leaf,leaf2][k%2],-3.74+.009*k,-2.2+k*.316,1.65+random.random()*.36,.035,.38,.39)
for y in [-2.3,.7,-.8]:
 box('Frame',mint,-3.54,y,2.69,.2,.135 if y!=-.8 else .078,2.25)
for z in [1.58,3.8,3.16]:
 box('Frame',mint,-3.54,-.8,z,.19,3.15 if z!=3.16 else 2.96,.13 if z!=3.16 else .075)
box('Sill',edge,-3.45,-.8,1.53,.49,3.38,.127,.043)
group('11 | Wall lamps')
bulb=mat('Opal','FFE0A2',2.4)
for x in [-2.21,2.21]:
 box('Backplate',brass,x,3.536,3.43,.19,.146,.38,.05)
 box('Arm',mint,x,3.34,3.53,.08,.46,.083,.03)
 oval('Shade',mint,x,3.13,3.42,.351,.351,.149)
 oval('Rim',brass,x,3.13,3.36,.359,.359,.036)
 oval('Globe',bulb,x,3.13,3.285,.2,.2,.18)
 b.ops.object.light_add(type='POINT',location=(x,3.04,3.22))
 a=b.context.object;a.data.energy=32;a.data.shadow_soft_size=.32;a.data.color=(1,.63,.31)
group('12 | Room lighting')
box('Backdrop',mat('Sage','A5C9C4'),0,0,-.471,200,200,.15)
def aim(o,t):o.rotation_euler=(Vector(t)-o.location).to_track_quat('-Z','Y').to_euler()
for loc,power,size,color in [((-2,-4,8),1000,5,(1,.85,.68)),((5,-3,6),750,5,(.83,.92,1)),((-2,2,7),600,4,(1,.92,.8))]:
 b.ops.object.light_add(type='AREA',location=loc)
 a=b.context.object;a.data.energy=power;a.data.size=size;a.data.color=color;aim(a,(0,0,1))
b.ops.object.camera_add(location=(10,-10,9.94))
cam=b.context.object;cam.name='Room | Isometric';s.camera=cam;cam.data.type='ORTHO';cam.data.ortho_scale=11.78
aim(cam,(0,0,1.84))
s.render.resolution_x=1080;s.render.resolution_y=1000;s.cycles.samples=12
base=os.path.abspath('outputs/Raccoon_Shop')
s.render.filepath='//Raccoon_Shop.png'
b.ops.object.select_all(action='DESELECT')
b.ops.wm.save_as_mainfile(filepath=base+'.blend')
s.render.filepath=base+'.png'
b.ops.render.render(write_still=True)
