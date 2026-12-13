import bpy as b, math, os
from math import pi, sin, cos
b.ops.wm.read_factory_settings(use_empty=True)
red='D94625';iv='FFEBC1';ink='27303A';metal='93ADB2';black='141B28';amber='FFA720';white='FFF6CA';rust='933922'
materials={}
def coat(color):
 if color not in materials:
  a=b.data.materials.new(color);a.use_nodes=True
  a.diffuse_color=tuple((int(color[j:j+2],16)/255)**2.2 for j in (0,2,4))+(1,)
  p=next(n for n in a.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
  p.inputs[0].default_value=a.diffuse_color;p.inputs[2].default_value=.38
  materials[color]=a
 o=b.context.object;o.data.materials.append(materials[color]);o.data.shade_smooth()
 return o
def box(c,x,y,z,w,h,d,r=.028):
 b.ops.mesh.primitive_cube_add(size=1,location=(x,-z,y))
 o=coat(c);o.dimensions=(w,d,h)
 b.ops.object.transform_apply(location=False,rotation=False,scale=True)
 mod=o.modifiers.new('Bevel','BEVEL');mod.width=r;mod.segments=4
 o.modifiers.new('Normals','WEIGHTED_NORMAL')
 return o
def disc(c,x,y,z,r,d,front=True):
 b.ops.mesh.primitive_cylinder_add(vertices=32,radius=r,depth=d,location=(x,-z,y),rotation=(0,pi/2,0) if front else (pi/2,0,0))
 o=coat(c);mod=o.modifiers.new('Bevel','BEVEL');mod.width=.023;mod.segments=3
 o.modifiers.new('Normals','WEIGHTED_NORMAL')
def export(name):
 b.ops.object.select_all(action='SELECT');b.ops.object.convert(target='MESH');b.ops.object.join()
 b.ops.object.transform_apply(location=True,rotation=True,scale=True)
 b.context.object.name=name
 b.ops.export_scene.gltf(filepath=os.path.abspath('gumeong-iso/shop3d/models/'+name+'.glb'),export_texcoords=False,export_animations=False)
 b.ops.object.delete()
box(ink,0,.405,0,6.4,.45,2.34,.09)
box(red,0,.741,0,6.62,.58,2.78,.15)
box(iv,-1.35,2.19,0,3.86,3.11,2.84,.135)
box(red,-1.35,1.26,0,3.88,.336,2.85,.042)
box(ink,-1.33,2.126,1.434,2.66,2.58,.06)
box('764731',-1.33,2.126,1.47,2.45,2.37,.038)
box(red,1.9,1,0,2.79,.744,2.764,.11)
box(red,1.9,3.53,0,3.08,.288,3.02,.134)
box(iv,1.88,3.702,0,2.85,.13,2.82,.06)
box(ink,1.02,1.519,0,.233,1.3,1.39,.086)
box(ink,2.966,1.45,0,.716,.59,2.59,.093)
box(red,3.134,1.213,0,.57,1.128,2.774,.16)
box(iv,3.36,.643,0,.403,.354,3.01,.094)
box(ink,3.406,1.198,0,.115,.584,1.359,.051)
for j in range(4):box(metal,3.468,1.01+.119*j,0,.043,.043,1.214)
disc(red,3.506,1.218,0,.184,.06)
disc(iv,3.54,1.218,0,.106,.037)
box(ink,3.566,.649,0,.054,.26,.763)
box(amber,3.595,.65,0,.022,.188,.683)
for j in range(4):box(ink,3.61,.65,(j-1.5)*.135,.013,.106,.065)
for side in [-1,1]:
 for x in [-3.146,.423]:box('E2B680',x,2.187,side*1.411,.092,2.87,.062)
 for x in [.675,3.112]:box(red,x,2.353,side*1.304,.145,2.25,.149,.056)
 box(red,2.884,2.113,side*1.565,.135,.112,.602)
 box(ink,2.894,2.222,side*1.855,.207,.55,.341,.08)
 box(metal,2.785,2.221,side*1.855,.03,.414,.243)
 box(ink,3.282,1.906,side*.592,.074,.062,.96).rotation_euler.x=.23
 disc(ink,3.411,1.316,side*1.017,.307,.128)
 disc(iv,3.48,1.316,side*1.017,.254,.078)
 disc('FFF7DC',3.521,1.316,side*1.017,.186,.046)
 box(rust,3.408,.929,side*1.02,.071,.165,.359)
 box(ink,-3.288,.946,side*1.059,.106,.456,.405)
 box('FD3029',-3.351,1.012,side*1.059,.047,.221,.324)
 box(amber,-3.351,.833,side*1.059,.047,.09,.324)
 box(iv,.014,.555,side*1.39,2.38,.136,.311)
 for x in [-2.08,2.12]:
  disc(ink,x,.423,side*1.38,.679,.124,False)
  box(ink,x-.66,.316,side*1.338,.093,.62,.381)
box(red,1.915,1.312,-1.348,2.277,.905,.114)
b.ops.mesh.primitive_torus_add(major_radius=.333,minor_radius=.053,major_segments=28,minor_segments=8,location=(2.632,0,1.754),rotation=(0,1.05,0))
coat(ink)
box(ink,2.63,1.746,0,.09,.084,.675)
box(ink,2.82,1.619,0,.45,.138,.135).rotation_euler.y=.55
export('delivery_van')
disc(black,0,0,0,.599,.415,False)
for side in [-1,1]:
 disc(metal,0,0,side*.215,.396,.072,False)
 disc(ink,0,0,side*.251,.295,.043,False)
 disc(iv,0,0,side*.284,.182,.071,False)
 for j in range(6):
  a=j*pi/3
  disc(metal,.234*cos(a),.234*sin(a),side*.28,.039,.034,False)
export('van_tire')
