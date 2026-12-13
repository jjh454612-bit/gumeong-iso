import bpy as b, math as m, os
from math import sin,cos,pi,sqrt
from mathutils import Vector
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
b.context.preferences.filepaths.save_version=0
base=os.path.abspath('outputs')+'/Raccoon'
def rgb(h):
 return tuple(((int(h[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4))+(1,)
def mat(name,h,rough=.68):
 a=b.data.materials.new(name);a.diffuse_color=rgb(h);a.use_nodes=True
 p=next(n for n in a.node_tree.nodes if n.type=='BSDF_PRINCIPLED');p.inputs[0].default_value=rgb(h);p.inputs[2].default_value=rough
 return a
fur=mat('Mushroom','AD907C');milk=mat('Cream','FFE3BA');dark=mat('Cocoa','634641');ink=mat('Espresso','30191D',.29);cap=mat('Chestnut','B8653F');rim=mat('Cinnamon','87402B');gold=mat('Honey','ECA64C');light=mat('Butter','FFCF79');white=mat('Glint','FFF9EC');bg=mat('Studio','C4DAD3')
def group(name):
 global coll
 coll=b.data.collections.new(name);s.collection.children.link(coll)
group('01 | Face')
root=b.data.objects.new('Raccoon | move me',None);coll.objects.link(root)
def finish(o,name,a):
 o.name=name;o.data.materials.append(a)
 for c in list(o.users_collection):c.objects.unlink(o)
 coll.objects.link(o);o.parent=root
 if o.type=='MESH':o.data.shade_smooth()
 return o
def ball(name,a,x,y,z,w,d,h,tilt=0):
 b.ops.mesh.primitive_uv_sphere_add(segments=56,ring_count=36,location=(x,y,z))
 o=finish(b.context.object,name,a);o.scale=(w,d,h);o.rotation_euler.y=tilt;return o
def line(name,a,r,*pts):
 c=b.data.curves.new(name,'CURVE');c.dimensions='3D';c.bevel_depth=r;c.bevel_resolution=4;c.resolution_u=18;c.use_fill_caps=True
 sp=c.splines.new('BEZIER');sp.bezier_points.add(len(pts)-1)
 for p,v in zip(sp.bezier_points,pts):p.co=v;p.handle_left_type=p.handle_right_type='AUTO'
 return finish(b.data.objects.new(name,c),name,a)
def mesh(name,a,v,f):
 data=b.data.meshes.new(name);data.from_pydata(v,[],f);data.update()
 return finish(b.data.objects.new(name,data),name,a)
def grid(name,a,n,k,fn,loop=True):
 return mesh(name,a,[fn(i/n,j/k) for j in range(k+1) for i in range(n+int(not loop))],[(j*(n+int(not loop))+i,j*(n+int(not loop))+(i+1)%(n+int(not loop)),(j+1)*(n+int(not loop))+(i+1)%(n+int(not loop)),(j+1)*(n+int(not loop))+i) for j in range(k) for i in range(n)])
def face(u,v):
 t=pi*(v-.5);z=1.91+.825*sin(t);r=max(0,cos(t))**.79
 return (1.151*r*(1-.14*sin(t))*sin(2*pi*u),-.876*r*cos(2*pi*u),z)
paint=mat('Mask | painted fur','AD907C')
tree=paint.node_tree
attr=tree.nodes.new('ShaderNodeVertexColor');attr.layer_name='Mask';attr.location=(-500,300)
tree.links.new(attr.outputs[0],next(n for n in tree.nodes if n.type=='BSDF_PRINCIPLED').inputs[0])
head=grid('Head',paint,480,240,face)
col=head.data.color_attributes.new(name='Mask',type='FLOAT_COLOR',domain='POINT')
for p in head.data.vertices:
 x,y,z=p.co;x=abs(x)
 h=fur
 if y<0:
  q=((x-.565)/.49)**2+((z-1.875+.19*(x-.565))/.404)**2
  r=((x-.577)/.427)**2+((z-1.83+.22*(x-.577))/.331)**2
  f=min(1,max(0,.5+(1.08-q)*11))
  g=min(1,max(0,.5+(1-r)*10))
  col.data[p.index].color=[(a*(1-f)+c*f)*(1-g)+d*g for a,c,d in zip(fur.diffuse_color,milk.diffuse_color,dark.diffuse_color)]
  continue
 col.data[p.index].color=h.diffuse_color
for i in (-1,1):
 ball('Ear',dark,i*.849,-.064,2.424,.28,.197,.375,-i*.36)
 ball('Ear lining',milk,i*.855,-.165,2.441,.233,.124,.31,-i*.36)
 ball('Ear center',dark,i*.853,-.212,2.413,.157,.096,.219,-i*.36)
 ball('Eye',ink,i*.443,-.812,1.905,.089,.061,.145).rotation_euler.z=i*.29
 ball('Catchlight',white,i*.443-.021,-.867,1.967,.022,.011,.022)
ball('Muzzle',milk,0,-.797,1.64,.431,.269,.293)
ball('Nose',ink,0,-1.051,1.775,.123,.072,.078)
for i in (-1,1):
 line('Smile',dark,.014,(0,-1.069,1.63),(.075*i,-1.055,1.583),(.159*i,-1.047,1.631))
line('Smile',dark,.014,(0,-1.067,1.72),(0,-1.069,1.63))
group('02 | Cap')
ball('Crown',cap,0,.025,2.61,.816,.729,.609)
ball('Band',rim,0,.025,2.627,.834,.752,.116)
ball('Peak trim',rim,0,-.62,2.584,.824,.57,.078)
ball('Peak',cap,0,-.625,2.612,.817,.563,.074)
ball('Top button',rim,0,.025,3.213,.095,.095,.05)
for ang in [-.77,.77,2.37,-2.37]:
 line('Panel piping',rim,.009,*[(.815*cos(t)*sin(ang),.025-.728*cos(t)*cos(ang),2.61+.61*sin(t)) for t in [.15,.45,.8,1.15,1.52]])
ball('Back tab',rim,0,.73,2.727,.2,.04,.109)
ball('Stud',light,0,.769,2.738,.055,.018,.055)
group('03 | Apron and paws')
ball('Body',fur,0,0,.823,.553,.45,.626)
ball('Shirt',milk,0,0,1.041,.569,.467,.404)
ball('Apron hem',rim,0,0,.549,.596,.492,.114)
ball('Apron',gold,0,0,.73,.613,.504,.399)
for i in [-1,1]:
 ball('Leg',fur,i*.277,0,.302,.207,.235,.261)
 ball('Boot',dark,i*.277,-.061,.141,.204,.281,.144)
 ball('Sleeve',milk,i*.558,0,.989,.201,.216,.247,-i*.28)
 ball('Arm',fur,i*.623,-.078,.799,.17,.197,.259,-i*.15)
 ball('Paw',dark,i*.625,-.167,.659,.155,.179,.165)
 line('Strap',rim,.066,(i*.30,-.34,.812),(i*.32,-.396,.946),(i*.381,-.314,1.156),(i*.361,.014,1.326),(i*.375,.328,1.144),(i*.32,.394,.946),(i*.30,.34,.812))
 ball('Button',light,i*.32,-.458,.95,.044,.024,.044)
ball('Pocket',light,0,-.486,.716,.224,.036,.14)
line('Pocket edge',rim,.012,(-.195,-.489,.769),(0,-.521,.777),(.195,-.489,.769))
group('04 | Ringed tail')
def tail(u,t):
 p=Vector((1.204*t,.296+.74*t-.24*t*t,.437-.354*sin(pi*t)+.365*t))
 d=Vector((1.204,.74-.48*t,.365-.354*pi*cos(pi*t))).normalized()
 a=d.cross(Vector((0,0,1))).normalized();v=d.cross(a)
 return p+(.168+.114*t)*min(1,sqrt(max(0,1-(max(0,t-.81)/.19)**2)))*(a*cos(2*pi*u)+v*sin(2*pi*u))
o=grid('Tail',dark,64,100,tail);o.data.materials.append(fur)
for f in o.data.polygons:
 t=f.index//64
 f.material_index=int(14<t<32 or 48<t<65 or 79<t<90)
group('05 | Studio')
b.ops.mesh.primitive_plane_add(size=200)
floor=finish(b.context.object,'Ground',bg);floor.parent=None
s.world=b.data.worlds.new('World');s.world.color=(.48,.46,.43)
def aim(o,target):
 o.rotation_euler=(Vector(target)-o.location).to_track_quat('-Z','Y').to_euler()
for pos,power,size,color in [((-4,-4,6),580,4,(1,.84,.7)),((4,-3,4),360,4,(.8,.9,1)),((1,3,5),650,3,(1,.87,.71))]:
 a=b.data.lights.new('Softbox','AREA');a.energy=power;a.shape='DISK';a.size=size;a.color=color
 ob=b.data.objects.new('Light',a);coll.objects.link(ob);ob.location=pos;aim(ob,(0,0,1.5))
s.render.engine='CYCLES';s.cycles.samples=8;s.cycles.use_denoising=True
s.render.resolution_x=s.render.resolution_y=720;s.render.resolution_percentage=100
s.view_settings.view_transform='AgX';s.view_settings.look='AgX - Medium High Contrast'
b.ops.object.select_all(action='DESELECT')
for name,deg,elev in [('Hero',29,10),('Front',0,0),('Side',90,0),('Back',180,0)]:
 a=b.data.cameras.new(name);a.type='ORTHO';a.ortho_scale=3.92
 cam=b.data.objects.new(name,a);coll.objects.link(cam)
 az=m.radians(deg);cam.location=(9*sin(az),-9*cos(az),1.62+9*m.tan(m.radians(elev)));aim(cam,(0,0,1.62))
for area in b.context.screen.areas:
 if area.type=='VIEW_3D':
  sp=area.spaces.active;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.shading.color_type='MATERIAL'
for area in b.context.screen.areas:
 if area.type=='VIEW_3D':area.spaces.active.shading.color_type='VERTEX'
s.camera=b.data.objects['Hero'];s.render.filepath='//Raccoon_Hero.png'
b.ops.wm.save_as_mainfile(filepath=base+'.blend')
for name in ['Hero','Front','Side','Back']:
 s.camera=b.data.objects[name];s.render.filepath=base+'_'+name+'.png'
 b.ops.render.render(write_still=True)
