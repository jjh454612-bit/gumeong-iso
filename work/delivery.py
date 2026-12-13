import bpy as b, os, math
from mathutils import Vector
s=b.context.scene
root=b.data.objects['Raccoon | move me']
base=os.path.abspath('outputs/Raccoon_Delivery')
b.context.preferences.filepaths.save_version=0
body=next(c for c in b.data.collections if c.name.startswith('03'))
body.name='03 | Courier uniform'
for o in list(body.objects):
 if o.name.split('.')[0] in ['Sleeve','Arm','Paw','Pocket','Pocket edge']:
  b.data.objects.remove(o,do_unlink=True)
def material(name,h):
 a=b.data.materials.new(name)
 a.use_nodes=True
 a.diffuse_color=tuple(((int(h[j:j+2],16)/255+.055)/1.055)**2.4 for j in [0,2,4])+(1,)
 p=next(n for n in a.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
 p.inputs[0].default_value=a.diffuse_color
 p.inputs[2].default_value=.72
 return a
def link(o,n,a):
 for c in list(o.users_collection):c.objects.unlink(o)
 coll.objects.link(o)
 o.name=n;o.parent=root;o.data.materials.append(a)
 o.data.shade_smooth()
 return o
def oval(n,a,start,end,w,d,extra):
 v=Vector(end)-Vector(start)
 b.ops.mesh.primitive_uv_sphere_add(segments=48,ring_count=32,location=(Vector(start)+Vector(end))/2)
 o=link(b.context.object,n,b.data.materials[a])
 o.rotation_euler=v.to_track_quat('Z','Y').to_euler()
 o.scale=(w,d,v.length/2+extra)
coll=body
for i in [-1,1]:
 oval('Sleeve','Cream',(.49*i,-.065,1.02),(.652*i,-.366,.892),.193,.194,.121)
 oval('Forearm','Mushroom',(.65*i,-.324,.88),(.716*i,-.816,.693),.155,.162,.126)
 oval('Paw','Cocoa',(.704*i,-.807,.683),(.642*i,-1.055,.61),.159,.162,.098)
 oval('Thumb','Cocoa',(.708*i,-.92,.76),(.674*i,-1.035,.795),.085,.086,.055)
coll=b.data.collections.new('06 | Parcel')
s.collection.children.link(coll)
card=material('Kraft','D69856')
paper=material('Waybill','FFF4D8')
tape=material('Packing tape','FFD48C')
printmat=material('Postal print','654031')
red=material('Rust','B74825')
def box(n,a,x,y,z,w,d,h,r):
 b.ops.mesh.primitive_cube_add(size=1,location=(x,y,z))
 o=link(b.context.object,n,a)
 o.dimensions=(w,d,h)
 b.ops.object.transform_apply(location=False,rotation=False,scale=True)
 mod=o.modifiers.new('Soft corners','BEVEL');mod.width=r;mod.segments=5;mod.harden_normals=True
 o.modifiers.new('Normals','WEIGHTED_NORMAL')
 return o
box('Parcel',card,0,-.964,.794,1.29,.972,.664,.04)
box('Seal',tape,0,-.964,1.126,.201,.915,.006,.002)
box('Seal flap',tape,0,-1.45,1.022,.201,.006,.153,.002)
box('Fold',card,0,-.964,1.13,.006,.91,.002,.0007)
box('Waybill',paper,-.297,-1.452,.808,.488,.009,.317,.004)
for j,w in enumerate([.222,.318,.169]):
 box('Address',printmat,-.493+w/2,-1.458,.91-.036*j,w,.002,.013,.0005)
x=-.492
for j in [2,1,1,3,1,2,1,1,2,3,2,1,2,1,1,2,3,1,2]:
 box('Barcode',printmat,x,-1.458,.741,.006*j,.002,.085,.0005)
 x+=.006*j+.011
for x in [.325,.46]:
 box('Up',red,x,-1.452,.727,.026,.006,.135,.002)
 for i in [-1,1]:
  box('Up',red,x+i*.023,-1.452,.767,.026,.006,.089,.002).rotation_euler.y=-i*.72
box('Up',red,.392,-1.452,.629,.244,.006,.022,.002)
for i in [-1,1]:
 box('Side seal',tape,i*.646,-.964,1.022,.006,.16,.154,.002)
box('Cross tape',tape,0,-.964,1.125,1.23,.16,.005,.002)
for name in ['Hero','Front','Side','Back']:
 cam=b.data.objects[name]
 cam.data.ortho_scale=4.04
 if name=='Hero':
  cam.location=(5.45,-7.5,3.72)
  cam.rotation_euler=(Vector((0,-.16,1.57))-cam.location).to_track_quat('-Z','Y').to_euler()
 if name=='Side':cam.location.y=-.17
s.camera=b.data.objects['Hero']
s.render.filepath='//Raccoon_Delivery_Hero.png'
s.cycles.samples=16
b.ops.object.select_all(action='DESELECT')
b.ops.wm.save_as_mainfile(filepath=base+'.blend')
for name in ['Hero','Side','Front','Back']:
 s.camera=b.data.objects[name];s.render.filepath=base+'_'+name+'.png'
 b.ops.render.render(write_still=True)
