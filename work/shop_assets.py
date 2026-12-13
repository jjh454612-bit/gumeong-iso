import bpy as b, math, os
from math import pi
b.ops.wm.read_factory_settings(use_empty=True)
out=os.path.abspath('gumeong-iso/shop3d/models')
os.makedirs(out,exist_ok=True)
mats={}
def finish(c,n):
 o=b.context.object;o.name=n
 if c not in mats:
  a=b.data.materials.new(c);a.diffuse_color=tuple((int(c[j:j+2],16)/255)**2.2 for j in (0,2,4))+(1,)
  a.use_nodes=True
  p=next(n for n in a.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
  p.inputs[0].default_value=a.diffuse_color
  p.inputs[2].default_value=.72
  mats[c]=a
 o.data.materials.append(mats[c]);o.data.shade_smooth()
 return o
# coordinates x, height, toward viewer
def ball(c,x,z,y,w,h,d,a=0,n='part'):
 b.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,location=(x,-y,z))
 o=finish(c,n);o.scale=(w,d,h);o.rotation_euler.y=a
 return o
def box(c,x,z,y,w,h,d,r=.027):
 b.ops.mesh.primitive_cube_add(size=1,location=(x,-y,z))
 o=finish(c,'part');o.dimensions=(w,d,h)
 b.ops.object.transform_apply(location=False,rotation=False,scale=True)
 m=o.modifiers.new('Round','BEVEL');m.width=r;m.segments=2;m.harden_normals=True
 o.modifiers.new('Normals','WEIGHTED_NORMAL')
 return o
def save(id):
 if '--fridge-only' in __import__('sys').argv and id!='fridge':
  b.ops.object.select_all(action='SELECT');b.ops.object.delete()
  return
 b.ops.object.select_all(action='SELECT');b.ops.object.convert(target='MESH')
 for name in ['Cane','Grip']:
  pieces=[o for o in b.context.scene.objects if o.name.startswith(name)]
  if not pieces:continue
  b.ops.object.select_all(action='DESELECT')
  for o in pieces:o.select_set(True)
  b.context.view_layer.objects.active=pieces[0]
  if len(pieces)>1:b.ops.object.join()
  b.ops.object.transform_apply(location=True,rotation=True,scale=True)
 b.ops.object.select_all(action='DESELECT')
 for o in b.context.scene.objects:
  if o.name.startswith('part'):o.select_set(True)
 b.context.view_layer.objects.active=b.context.selected_objects[0]
 b.ops.object.join();o=b.context.object;o.name='Body'
 b.ops.object.transform_apply(location=True,rotation=True,scale=True)
 b.ops.export_scene.gltf(filepath=out+'/'+id+'.glb',export_texcoords=False,export_animations=False)
 b.ops.object.select_all(action='SELECT');b.ops.object.delete()
W='FFF0D8';K='38212A';P='FD9292';Y='FFB432';R='D84437';D='70402A'
def tube(c,pts,r,n='part'):
 curve=b.data.curves.new(n,'CURVE')
 curve.dimensions='3D';curve.resolution_u=6;curve.bevel_depth=r;curve.bevel_resolution=3;curve.use_fill_caps=True
 sp=curve.splines.new('BEZIER');sp.bezier_points.add(len(pts)-1)
 for p,(x,z,y) in zip(sp.bezier_points,pts):
  p.co=(x,-y,z);p.handle_left_type='AUTO';p.handle_right_type='AUTO'
 o=b.data.objects.new(n,curve);b.context.collection.objects.link(o)
 o.data.materials.append(mats[c])
 return o
def cloth(c,rows):
 v=[];f=[];N=32
 for j,(z,w,d) in enumerate(rows):
  for k in range(N):
   a=k*2*pi/N;v.append((math.sin(a)*w,-math.cos(a)*d,z))
   i=j*N+k;l=j*N+(k+1)%N
   if j:f.append((i-N,l-N,l,i))
 f.extend([tuple(reversed(range(N))),tuple(range(len(v)-N,len(v)))])
 mesh=b.data.meshes.new('cloth');mesh.from_pydata(v,[],f);mesh.update()
 o=b.data.objects.new('part',mesh);b.context.collection.objects.link(o)
 b.context.view_layer.objects.active=o;finish(c,'part')
def outfit(id,fur,shirt):
 vest=id in ('wdog','turtle','hamster')
 apron=id in ('cat','wcat')
 office=id in ('bear','penguin')
 white='FFFBEE';navy='203056';gold='F8B943';leather='24212A'
 ball(fur if id=='chick' else shirt,0,.813,0,.593,.596,.492)
 if id=='chick':
  box('BE2238',0,.809,-.526,.877,.798,.404,.128)
  box('F44338',0,.975,-.696,.878,.385,.162,.077)
  box('E32A31',0,.65,-.749,.594,.225,.085,.046)
  ball(gold,0,.876,-.788,.065,.067,.026)
  for i in (-1,1):
   tube('BE2238',[(i*.31,.93,-.59),(i*.41,1.176,-.04),(i*.41,1.053,.339),(i*.41,.793,.38),(i*.437,.663,-.402)],.054)
 if vest or id=='bear':
  cloth(shirt,[(.365,.43,.376),(.406,.55,.447),(.76,.605,.507),(1.04,.564,.475),(1.22,.417,.35)])
  for i in [-1,1]:
   ball(shirt if id=='bear' else white,i*.567,.914,.063,.196,.234,.205,-i*.28)
   ball(white,i*.145,1.081,.481,.177,.135,.068,-i*.55)
  if vest:
   for j in [0,1,2]:ball(gold,0,.817-.154*j,.514,.039,.039,.026)
   if id=='hamster':
    box(white,.279,.811,.46,.235,.123,.055).rotation_euler.z=.375
    ball('338451',.284,.811,.493,.044,.044,.017)
   if id=='wdog':
    ball(navy,0,.94,.51,.085,.127,.041)
    ball(gold,.292,.768,.455,.072,.087,.031)
   if id=='turtle':
    for i in [-1,1]:box('9A6841',.29*i,.617,.445,.205,.045,.045).rotation_euler.z=i*.39
  else:
   box('9F283B',0,.803,.534,.153,.401,.062,.025)
   box('9F283B',0,.616,.533,.118,.118,.057,.012).rotation_euler.y=.785
   ball('BB3347',0,1.017,.541,.105,.089,.062)
 if office:
  x=.827
  box(leather,x,.342,.136,.79,.508,.31,.061)
  box('373543',x,.436,.28,.778,.243,.069,.025)
  box(gold,x,.351,.328,.123,.085,.025,.01)
  tube(leather,[(x-.161,.579,.13),(x-.142,.732,.13),(x+.142,.732,.13),(x+.161,.579,.13)],.037)
  ball(fur,.746,.762,.137,.152,.155,.17)
 if id=='turtle':
  ball('744125',.809,.049,.344,.063,.049,.062,n='Cane')
  tube('744125',[(.809,.043,.344),(.809,.797,.344),(.784,.92,.344),(.65,.931,.344),(.61,.854,.344)],.049,'Cane')
  ball(fur,.672,.882,.31,.146,.132,.141,n='Grip')
  ball(gold,.81,.709,.344,.055,.041,.055,n='Cane')
 if id=='gcat':
  cloth(shirt,[(.312,.69,.586),(.361,.735,.602),(.487,.677,.567),(.824,.537,.461)])
  cloth('FFC2D6',[(.356,.74,.605),(.409,.72,.601)])
  cloth('B93868',[(.743,.613,.507),(.831,.614,.513)])
  for i in [-1,1]:
   ball(W,i*.147,1.09,.443,.191,.133,.074,-i*.38)
   ball('C53268',i*.107,.819,.531,.127,.099,.065)
  ball('FFABBF',0,.819,.571,.068,.065,.05)
 if apron:
  cloth(shirt,[(.326,.546,.455),(.382,.592,.485),(.766,.616,.516),(.818,.604,.511)])
  box(shirt,0,.917,.436,.731,.496,.169,.064)
  for i in [-1,1]:
   tube(shirt,[(i*.293,1.002,.498),(i*.382,1.20,.162),(i*.35,1.126,-.283),(i*.18,.79,-.49)],.064)
   ball(gold,i*.253,1.024,.532,.045,.045,.023)
  box('207344' if id=='cat' else 'AE202A',0,.601,.504,.506,.224,.066,.04)
  box(W,0,.698,.541,.471,.034,.022,.009)
  ball(gold,0,.586,.546,.058,.06,.019)
 if id in ('cat','gcat','wcat','dog','wdog'):
  ball(fur,.68,1.194,-1.002,.141,.14,.144,n='TailTip')
  tube(fur,[(0,.595,-.325),(.194,.595,-.713),(.564,.823,-.973),(.68,1.194,-1.002)],.14,'Tail')
 if id=='rabbit':ball(W,0,.657,-.475,.225,.222,.217,n='Tail')
def skull(fur):
 b.ops.mesh.primitive_uv_sphere_add(segments=64,ring_count=40)
 o=finish(fur,'part')
 for v in o.data.vertices:
  x,y,t=v.co
  v.co=(x*1.124*(1-.114*t),y*.891*(1-.057*t),1.926+.905*t)
 o.data.update()
def stripe(c,i):
 # Follow the skull from the forehead over the crown.
 verts=[];faces=[]
 for j in range(33):
  u=j/32
  a=.398+abs(i)*.121+u*1.19
  for k in range(5):
   x=i*(.276+.068*u)+(k-2)*.046*math.sin(pi*u)**.39
   t=math.sin(a)*math.sqrt(1-(x/1.03)**2)
   y=.891*(1-.057*t)*math.sqrt(max(0,1-t*t-(x/(1.124*(1-.114*t)))**2))
   verts.append((x,-y-.004,1.926+.905*t+.005))
   q=j*5+k
   if j and k:faces.append((q-6,q-5,q,q-1))
 data=b.data.meshes.new('Tabby stripe');data.from_pydata(verts,[],faces);data.update()
 o=b.data.objects.new('part',data);b.context.collection.objects.link(o)
 b.context.view_layer.objects.active=o;finish(c,'part')
animals={
 'cat':('F8A639','BA6327','39854D'),'gcat':('A1A3AE','535565','E983A4'),'wcat':('FFF4E6','ECA6A1','BD3635'),
 'dog':('E9AD69','A55B36','3368B3'),'wdog':('FFFAEA','E5C9B1','304776'),
 'bear':('AC653F','673529','78C6F3'),'hamster':('DF9245','9D4D36','309457'),
 'penguin':('303243','202233','303243'),'chick':('FFE057','F8A52A','EA6041'),
 'rabbit':('FFF4EA','E99699','DE6159'),'turtle':('86BC47','3C762D','D4AF78')}
for id,(fur,trim,shirt) in animals.items():
 cat='cat' in id;dog='dog' in id;bird=id in ('chick','penguin')
 outfit(id,fur,shirt)
 skull(fur)
 if id=='turtle':
  ball(trim,0,.801,-.355,.716,.709,.4)
  ball('AED34C',0,.8,-.48,.653,.637,.309)
  for i in [-1,1]:
   ball('FFFAF1',i*.173,1.624,.868,.219,.093,.086,i*.235)
   ball('FFFAF1',i*.316,1.571,.823,.109,.06,.059,-i*.27)
  ball('FFFAF1',0,1.426,.73,.126,.119,.084)
 if id in ('cat','gcat'):
  for i in [-1,0,1]:stripe(trim,i)
 if id=='chick':
  for i in [-1,1]:ball(fur,i*.096,2.81,0,.091,.182,.092,i*.55)
 if id=='hamster':ball(W,0,1.62,.568,.97,.55,.35)
 if id=='penguin':ball(W,0,.82,.326,.47,.512,.198)
 for i in [-1,1]:
  if cat:
   for c,y,w,h in [(fur,0,.447,.813),(P,.179,.278,.55)]:
    b.ops.mesh.primitive_cone_add(vertices=12,radius1=w,radius2=.065,depth=h,location=(i*.77,-y,2.606))
    o=finish(c,'part');o.rotation_euler.y=i*.274;o.scale.y=.69
    mod=o.modifiers.new('tip','BEVEL');mod.width=.073;mod.segments=3
  elif dog:ball(trim,i*.998,1.986,.065,.355,.616,.382,-i*.286)
  elif id=='rabbit':
   ball(fur,i*.428,2.883,0,.269,.706,.217,i*.15)
   ball(P,i*.428,2.938,.166,.134,.513,.065,i*.15)
  elif id in ('bear','hamster'):
   ball(fur,i*.81,2.55,0,.345,.34,.238)
   ball(trim if id=='bear' else P,i*.81,2.55,.163,.218,.22,.119)
  if id=='penguin':ball(W,i*.37,1.819,.629,.485,.51,.255)
  if cat or dog or id=='bear':ball(W,i*.13,1.678,.82,.263,.211,.162)
  eye_depth=.888 if id in ('penguin','hamster') else .813
  ball(K,i*.422,1.934,eye_depth,.082,.129,.056)
  ball('FFFFFF',i*.422-.019,1.982,eye_depth+.05,.022,.024,.013)
  ball(P if id!='turtle' else 'B5D55C',i*.688,1.704,.708,.14,.073,.046)
  arm='ArmL' if i<0 else 'ArmR'
  if id=='turtle' and i==1:
   ball(fur,.607,.855,.168,.137,.147,.219,n='Grip')
  elif id in ('wdog','bear','hamster','turtle'):
   ball(fur,i*.611,.692,.099,.159,.19,.161,-i*.22,n=arm)
  else:ball(fur,i*.561,.828,.058,.179,.322,.187,-i*.22,n=arm)
  ball(Y if bird else fur,i*.274,.181,.053,.221,.185,.29,n='Left' if i<0 else 'Right')
  if id in ('dog','rabbit'):
   ball(W,i*.277,1.156,.357,.195,.116,.107,i*.38)
 if bird:ball('FF9523',0,1.713,.882,.182,.091,.155)
 else:
  if id!='turtle':ball(P if cat or id in ('rabbit','hamster') else K,0,1.761,.973 if cat or dog or id=='bear' else .901,.093,.065,.063)
  for i in [-1,1]:ball(K,i*.061,1.494 if id=='turtle' else 1.604,.974 if cat or dog or id=='bear' else (.918 if id=='hamster' else (.819 if id=='turtle' else .854)),.077,.021,.018,-i*.24)
 if id in ('dog','rabbit'):ball(Y,0,.965,.48,.062,.062,.038)
 save(id)
if '--animals-only' in __import__('sys').argv: raise SystemExit(0)
wood='BC7441';honey='EDA55D';teal='377F85';ice='ACDEE6'
box(D,0,1.46,-.562,2.88,2.9,.12)
for i in [-1,1]:box(wood,1.381*i,1.462,0,.132,2.92,1.32)
for z in [.18,1.051,1.922,2.85]:
 box(wood,0,z,0,2.83,.149,1.34)
 box(honey,0,z+.04,.669,2.86,.095,.062)
 if z<2.8:
  for x in [-.66,.66]:box(W,x,z,.705,.31,.126,.024)
save('shelf')
box(wood,0,.806,0,2.84,1.602,1.61,.086)
box(D,0,.137,0,2.9,.248,1.66)
box(honey,0,1.664,0,3,.186,1.85,.066)
box('FFD389',0,.89,.812,2.56,1.05,.052)
box(W,-.55,1.93,0,1.21,.369,.916,.071)
box(K,-.55,2.15,0,.916,.226,.595)
box(teal,-.55,2.299,.07,.831,.285,.393)
box('96E7BF',-.55,2.3,.276,.674,.149,.026)
box(D,.702,1.766,.156,.761,.079,.534)
box('EFAF5B',.702,1.81,.156,.651,.04,.429)
save('counter')
box(R,0,2.126,-.48,2.687,4.252,1.09,.102)
box('233642',0,2.05,.052,2.514,4.032,.15)
for i in [-1,1]:box('852F29',i*1.238,2.035,.482,.149,4.05,1.055)
box(W,0,3.948,.54,2.68,.559,1.12,.064)
box('FFCE59',0,3.955,1.107,2.42,.349,.037)
box('3F4852',0,.257,.534,2.68,.514,1.1)
for j in range(3):box('182836',0,.128+j*.105,1.09,2.19,.038,.03)
for j in range(5):
 z=.533+j*.63
 box(ice,0,z,.557,2.42,.073,.942)
save('fridge')
box(W,0,.855,0,2.978,1.643,1.881,.102)
for h in [.235,1.357]:box(R,0,h,0,3.004,.185,1.901,.044)
box(teal,0,1.696,0,3.049,.181,1.99,.064)
for i in [-1,1]:
 box(ice,i*.741,1.795,0,1.37,.059,1.718)
 box(W,i*.187,1.874,0,.087,.11,.594)
ball(R,0,.821,.94,.561,.435,.042)
for i in range(3):box(W,0,.82,.984,.601,.067,.027).rotation_euler.y=pi*i/3
save('freezer')
for j,id in enumerate(['candy','pen','eraser','note','snack','drink','icecream','ramen']):
 c=['EC5243','368DCB','4DA990','F5BE43','F89122','52ADB3','F384A6','CA3934'][j]
 if id in ('drink','ramen','icecream'):
  for z,r,h,col in [(.21,.152,.42,c),(.233,.155,.142,W),(.442,.169,.056,R if j==7 else Y)]:
   b.ops.mesh.primitive_cylinder_add(vertices=16,radius=r,depth=h,location=(0,0,z))
   finish(col,'part')
  if id=='drink':box(teal,0,.517,0,.17,.128,.17)
 elif id=='pen':
  box(c,0,.139,0,.311,.27,.28)
  for k in [-1,0,1]:box([Y,R,teal][k+1],k*.088,.42,0,.062,.4+.066*k,.062)
 elif id in ('eraser','note'):
  for k in range(4):
   box(c if k%2==0 else W,0,.065+.124*k,0,.326,.12,.37)
 else:
  box(c,0,.305,0,.305,.588,.389,.043)
  box(W,0,.348,0,.31,.221,.394)
  ball(c,0,.353,.2,.09,.09,.016)
  box(Y if j%2==0 else K,0,.576,0,.32,.068,.408)
 save(id)
