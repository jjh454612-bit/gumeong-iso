"""Run with Blender -b -t 6 -P tools/build_arcade.py. Dimensions use (right,front,up)."""
import bpy as b, bmesh, json, struct, sys
from mathutils import Vector, Matrix
claw_only='--claw-only' in sys.argv
from pathlib import Path
from math import pi, sin, cos
root=Path(__file__).resolve().parents[1]
out=root/'shop3d/models/furniture'
prev=root/'.godot/arcade'
prev.mkdir(parents=True,exist_ok=True)
b.ops.wm.read_factory_settings(use_empty=True)
scene=b.context.scene
groups={}
materials={}
def xyz(p):
    x,d,z=p
    return Vector((x,-d,z))
def mat(key):
    if key in materials:return materials[key]
    m=materials[key]=b.data.materials.new(key)
    m.use_nodes=True
    bs=m.node_tree.nodes.get('Principled BSDF')
    col={'glass':'A3DEEA','screen':'86A68D'}.get(key,key)
    rgb=[((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(col)]
    bs.inputs['Base Color'].default_value=(*rgb,1)
    bs.inputs['Roughness'].default_value=.27 if key in ('glass','screen') else .48
    if key=='glass':
        bs.inputs['Alpha'].default_value= .073
        m.surface_render_method='BLENDED'
    return m
def start(name):
    global base
    base=b.data.objects.new(name,None)
    scene.collection.objects.link(base)
    groups[name]=[base]
    part('Body')
def part(s,p=(0,0,0)):
    global obj,bm,palette
    obj=b.data.objects.new(base.name+'_'+s,b.data.meshes.new(s))
    scene.collection.objects.link(obj)
    groups[base.name].append(obj)
    obj.parent=base
    obj.location=xyz(p)
    bm=bmesh.new()
    palette=[]
def finish():
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    assert all(e.is_manifold and e.is_contiguous for e in bm.edges)
    bm.to_mesh(obj.data)
    bm.free()
    for k in palette:obj.data.materials.append(mat(k))
    if obj.name.endswith('_Screen'):
        uv=obj.data.uv_layers.new()
        for l in obj.data.loops:
            x,y,z=obj.data.vertices[l.vertex_index].co
            uv.data[l.index].uv=(max(0,min(1,x/1.44+.5)),max(0,min(1,z/1.24+.5)))
    print(obj.name,sum(len(f.vertices)-2 for f in obj.data.polygons),flush=True)
def solid(c,v,f,r=0,smooth=False,seg=2):
    if c not in palette:palette.append(c)
    vs=[bm.verts.new(xyz(p)-obj.location) for p in v]
    fs=[bm.faces.new([vs[i] for i in face]) for face in f]
    for a in fs:
        a.material_index=palette.index(c)
        a.smooth=smooth
    bmesh.ops.recalc_face_normals(bm,faces=fs)
    if r:
        edges={e for a in fs for e in a.edges if e.calc_face_angle()>.35}
        bmesh.ops.bevel(bm,geom=list(edges)+vs,offset=r,profile=.5,segments=1 if r<.036 else seg,affect='EDGES',clamp_overlap=True,material=palette.index(c))
def loft(c,rows,r=0,loop=False,smooth=False,seg=2):
    n=len(rows[0])
    N=n*len(rows)
    faces=[] if loop else [range(n),range(N-n,N)]
    for j in range(0,N-(0 if loop else n),n):
        for i in range(n):
            a=j+i
            k=j+(i+1)%n
            faces.append((a,k,(k+n)%N,(a+n)%N))
    solid(c,sum(rows,[]),faces,r,smooth,seg)
def side(c,x,w,profile,r=.02):
    loft(c,[[(X,d,z) for d,z in profile] for X in (x-w/2,x+w/2)],r)
def box(c,x,d,z,w,l,h,r=.02,seg=2):
    loft(c,[[(x+i*w/2,d+j*l/2,Z) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]] for Z in (z-h/2,z+h/2)],r,seg=seg)
def ring(n):
    return [(cos(2*pi*i/n),sin(2*pi*i/n)) for i in range(n)]
def rod(c,a,bp,r,n=10,r2=None):
    t=(Vector(bp)-Vector(a)).normalized()
    u=t.orthogonal().normalized()
    v=t.cross(u)
    loft(c,[[Vector(p)+R*(u*i+v*j) for i,j in ring(n)] for p,R in [(a,r),(bp,r2 or r)]])
def disk(c,x,d,z,r,h):
    rod(c,(x,d,z),(x,d,z+h),r,12)
def ball(c,x,d,z,w,l=None,h=None,n=12,k=7):
    rows=[]
    for j in range(1,k):
        a=pi*j/k
        rows.append([(x+w*i*sin(a),d+(l or w)*q*sin(a),z+(h or w)*cos(a)) for i,q in ring(n)])
    v=sum(rows,[])+[(x,d,z+(h or w)),(x,d,z-(h or w))]
    f=[]
    for i in range(n):
        a=(i+1)%n
        f.extend([(i,a,-2),(i-n-2,a-n-2,-1)])
        for j in range(0,(k-2)*n,n):f.append((j+i,j+a,j+a+n,j+i+n))
    solid(c,v,f,smooth=True)
def stick(x,d,z,c):
    disk(dark,x,d,z,.145,.035)
    disk(metal,x,d,z+.034,.078,.022)
    rod(metal,(x,d,z+.04),(x-.048,d,z+.32),.042)
    ball(c,x-.048,d,z+.33,.145,n=12,k=8)
def button(x,d,z,c):
    disk(dark,x,d,z,.132,.03)
    disk(c,x,d,z+.026,.116,.042)
    ball(c,x,d,z+.072,.102,.102,.037,n=10,k=5)
dark='473535'
metal='A39B91'
wood='BB7849'
honey='E5A55F'
edge='854727'
red='EA4836'
yellow='FFCF46'
blue='438AD4'
start('arcade')
profile=[(-1.42,0),(.25,0),(.25,1.08),(.437,1.08),(.437,1.48),(-.24,1.48),(-.52,3.0),(-.4,3.13),(-.4,3.3),(-1.42,3.3)]
for s in (-1,1):
    side(wood,s*.948,.134,profile,.048)
    side(honey,s*.889,.065,[(d+.013,z+.002) for d,z in profile],.024)
box(wood,0,-.605,.583,1.76,1.63,1.166,.042)
box(edge,0,.213,.58,1.7,.022,1.12,.009)
box(wood,0,.227,.595,1.61,.026,1.045,.012)
box(wood,0,-.54,1.265,1.78,1.73,.35,.04)
box(honey,0,.043,1.373,1.78,.756,.17,.033)
side(dark,0,1.76,[(-1.37,1.39),(-.28,1.39),(-.595,3.19),(-1.37,3.19)],.036)
box(honey,0,-.916,3.19,1.78,.97,.17,.032)
box(wood,0,-1.362,2.3,1.77,.084,1.8,.03)
stick(-.57,.075,1.45,red)
for x,d,c in [(-.055,.122,red),(.244,.013,yellow),(.56,.045,blue)]:button(x,d,1.45,c)
box(metal,.47,.26,.787,.268,.052,.318,.021)
box(dark,.47,.292,.79,.047,.023,.185,.01)
for x in (.374,.566):
    for z in (.668,.907):rod(dark,(x,.28,z),(x,.293,z),.014,6)
box(dark,.47,.305,.357,.462,.16,.163,.035)
box(metal,.47,.392,.34,.474,.066,.152,.022)
for x in (.255,.685):box(metal,x,.317,.365,.048,.16,.158,.018)
# Tapered grain in the hardwood side panels
for s in (-1,1):
    for d,z,h in [(-.28,.77,.56),(-.721,1.18,.94),(-.88,2.61,.52),(-1.152,1.58,1.38),(.026,.49,.36)]:
        side(edge,s*1.014,.007,[(d,z-h),(d+.017,z-.14*h),(d,z+h),(d+.004,z-.14*h)],0)
    for a in (-1,1):
        side(edge,s*1.014,.007,[(-.872,1.13),(-.872+a*.052,1.47),(-.872,1.81),(-.872+a*.04,1.47)],0)
# Rounded CRT bezel
loft('665A51',[[(x*pow(abs(x)+1e-12,-.68)*w,-.45+b-.175*h*y*pow(abs(y)+1e-12,-.68),2.25+h*y*pow(abs(y)+1e-12,-.68)) for x,y in ring(20)] for w,h,b in [(.815,.707,-.05),(.812,.71,.046),(.763,.666,.078),(.704,.597,.049),(.708,.601,-.05)]],loop=True,smooth=True)
finish()
part('Screen',(0,-.452,2.25))
rows=[]
for size,bulge in [(1,-.09),(1,.045),(.955,.092),(.75,.112),(.42,.124),(.15,.128)]:
    def curve(i):return (1 if i>0 else -1)*abs(i)**.36
    rows.append([(.72*size*curve(i),-.452+bulge-.175*.62*size*curve(j),2.25+.62*size*curve(j)) for i,j in ring(24)])
loft('screen',rows,smooth=True)
finish()
part('Stool',(0,1,0))
loft(blue,[[(i*r,1+j*r,z) for i,j in ring(24)] for r,z in [(.111,.515),(.37,.515),(.425,.566),(.425,.686),(.408,.727),(.367,.75),(.104,.75),(.099,.73),(.099,.54)]],loop=True,smooth=True)
for i in (-1,1):
    for j in (-1,1):
        loft(blue,[[(i*a+x*r,1+j*a+y*r,z) for x,y in ring(8)] for a,z,r in [(.235,0,.084),(.235,.025,.093),(.212,.406,.111),(.195,.529,.149),(.179,.645,.162)]],smooth=True)
finish()
pink='F58490'
cream='FFDFB8'
white='FFF5DE'
brown='B8794D'
orange='F59C45'
sky='64BCEC'
start('claw_machine')
box(pink,0,-.17,.127,2.34,2.22,.254,.072)
box(cream,0,-.33,.808,2.25,1.82,1.218,.048)
# Front panel with recessed prize chute
def arch(r,low):
    return [(-r,low),(r,low)]+[(r*cos(i*pi/12),.49+r*sin(i*pi/12)) for i in range(13)]
def band(c,sections,r=0):
    loft(c,[[(x,d,z) for x,z in path] for d,path in sections],r,True)
outer=[(-1.063,.204),(1.063,.204),(1.063,.49)]+[(1.063-i*.2126,1.396) for i in range(11)]+[(-1.063,.49)]
band(cream,[(.54,outer),(.888,outer),(.888,arch(.318,.216)),(.54,arch(.318,.216))])
for x in (-1.084,1.084):box(cream,x,.693,.81,.099,.372,1.197,.034)
band(pink,[(.857,arch(.407,.16)),(.956,arch(.407,.16)),(.956,arch(.292,.266)),(.857,arch(.292,.266))],.02)
band(dark,[(.565,arch(.346,.218)),(.873,arch(.346,.218)),(.873,arch(.298,.262)),(.565,arch(.298,.262))])
loft(dark,[[(x,d,z) for x,z in arch(.325,.22)] for d in (.575,.597)])
box(pink,0,-.17,1.444,2.344,2.22,.26,.063)
box(cream,0,-1.171,2.65,2.246,.13,2.23,.045)
box(pink,0,-1.242,3.339,2.185,.028,.095,.012)
for s in (-1,1):
    for d in (-1.11,.79):box(cream,s*1.031,d,2.66,.181,.183,2.28,.04)
    box('glass',s*1.032,-.159,2.667,.021,1.764,2.218,0)
box('glass',0,.793,2.667,1.918,.021,2.216,0)
box(cream,0,-.17,3.772,2.252,2.11,.158,.04)
box(pink,0,-.17,3.856,2.346,2.22,.233,.065)
box(cream,0,-.17,3.971,1.923,1.809,.058,.025)
side(pink,-.2,1.57,[(.795,1.1),(1.432,1.1),(1.432,1.364),(.795,1.576)],.058)
side(cream,-.2,1.405,[(.941,1.46),(1.369,1.318),(1.369,1.399),(.941,1.541)],.016)
stick(-.697,1.178,1.439,pink)
button(-.213,1.21,1.44,white)
for x,w,c,h in [(.232,.204,metal,0),(.232,.062,dark,.018)]:
    side(c,x,w,[(1.045,1.447+h),(1.31,1.359+h),(1.31,1.436+h),(1.045,1.524+h)],.014)
for x in (-.949,.949):
    box(metal,x,-.15,3.388,.151,1.87,.137,.025)
rod(metal,(-.96,.344,3.368),(.96,.344,3.368),.044,12)
# Plush toys, including facial details visible from the shop camera
def toy(kind,x,d,z,c,yaw=0,tilt=0,size=1):
    first=len(bm.verts)
    def oval(col,a,q,h,w,l,t,n=6,k=4):
        ball(col,x+a,d+q,z+h,w,l,t,n,k)
    oval(c,0,-.045,-.196,.207,.175,.192,8,5)
    oval(c,0,0,0,.259,.212,.222,12,6)
    for s in (-1,1):
        oval(c,s*.181,.078,-.186,.073,.081,.09)
        oval(c,s*.103,.107,-.298,.087,.089,.065)
        oval(dark,s*.102,.195,.034,.022,.019,.028)
        if kind=='cat':
            rod(orange if s<0 else brown,(x+s*.147,d,z+.132),(x+s*.209,d,z+.288),.102,10,.019)
            oval(pink,s*.182,.051,.209,.036,.023,.042)
            for h in (-.012,-.052):
                rod(brown,(x+s*.139,d+.178,z+h),(x+s*.199,d+.14,z+h+.013),.008,5)
            rod(dark,(x,d+.216,z-.034),(x+s*.046,d+.21,z-.051),.009,6)
        elif kind in ('bear','pig'):
            oval(c,s*.179,-.016,.167,.088,.064,.09)
            oval(cream,s*.18,.035,.173,.054,.021,.054)
        else:oval(pink,s*.158,.161,-.025,.036,.017,.022)
    if kind in ('chick','bird'):
        oval(orange,0,.21,-.012,.069,.056,.038,8)
        oval(c,.039,-.016,.218,.041,.047,.052)
    elif kind=='pig':
        oval(cream,0,.21,-.025,.087,.041,.057,8)
        for s in (-1,1):oval(brown,s*.031,.249,-.02,.011,.01,.015,6,4)
    else:
        if kind=='bear':oval(cream,0,.204,-.032,.095,.039,.079)
        oval(dark,0,.247 if kind=='bear' else .213,-.008,.029,.017,.022)
    if obj.name.endswith('_Body'):
        pivot=xyz((x,d,z))
        rot=Matrix.Rotation(yaw*pi/180,3,'Z') @ Matrix.Rotation(tilt*pi/180,3,'Y')
        for v in list(bm.verts)[first:]:
            v.co=pivot+size*(rot @ (v.co-pivot))
            # Keep the entire vertical sweep of the front cat clear.
            assert v.co.y>-.23 or v.co.x>-.045 or v.co.x<-.57
box(cream,0,-.472,1.646,1.927,1.176,.178,.061)
toy('bear',.015,-.097,2.13,brown,9,6,1.12)
toy('pig',.663,-.093,2.13,pink,57,7,1.13)
toy('bird',-.662,-.105,2.13,sky,-57,-7,1.12)
toy('chick',.32,.437,1.933,yellow,17,-7,1.04)
toy('chick',-.65,-.736,2.14,orange,-80,8,1.13)
toy('pig',-.02,-.72,2.14,pink,-19,-8,1.14)
toy('bear',.64,-.728,2.14,cream,76,-9,1.14)
# Upper row straddles the two rows on the raised floor.
toy('bear',-.636,-.397,2.686,cream,-39,-12,1.13)
toy('cat',.004,-.491,2.748,orange,-8,9,1.14)
toy('bird',.635,-.412,2.663,sky,38,12,1.12)
finish()
part('Prize',(-.308,.455,2.141))
toy('cat',-.308,.455,1.919,white)
finish()
part('Claw',(-.308,.344,3.368))
x,d=-.308,.344
box(metal,x,d,3.368,.309,.319,.246,.044)
rod(dark,(x,d,3.29),(x,d,2.953),.022)
disk(metal,x,d,2.883,.074,.135)
disk(dark,x,d,2.846,.114,.06)
disk(metal,x,d,2.778,.061,.076)
for i,j in [(-.866,.5),(.866,.5),(0,-1)]:
    points=[(x+i*a,d+j*a,z) for a,z in [(.054,2.97),(.233,2.675),(.16,2.526)]]
    for a,p in zip(points,points[1:]):rod(metal,a,p,.026,8)
    ball(metal,*points[1],.031,n=8,k=4)
finish()
for name,obs in groups.items():
    if claw_only and name!='claw_machine':continue
    b.ops.object.select_all(action='DESELECT')
    for ob in obs:ob.select_set(True)
    path=out/(name+'.glb')
    b.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_yup=True,export_animations=False,export_vertex_color='NONE')
    data=path.read_bytes()
    doc=json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
    import numpy as np
    binary=28+struct.unpack_from('<I',data,12)[0]
    def read(index):
        a=doc['accessors'][index]
        v=doc['bufferViews'][a['bufferView']]
        dtype={5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]
        n={'VEC3':3,'VEC2':2,'SCALAR':1}[a['type']]
        return np.frombuffer(data,dtype,a['count']*n,binary+v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,n)
    tris=0
    bounds=[]
    for node in doc['nodes']:
        if 'mesh' not in node:continue
        for p in doc['meshes'][node['mesh']]['primitives']:
            assert 'COLOR_0' not in p['attributes']
            ps=read(p['attributes']['POSITION'])+node.get('translation',[0,0,0])
            bounds.append(ps)
            tri=ps[read(p['indices']).reshape(-1,3)]
            area=np.linalg.norm(np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]),axis=1)
            if area.min()<1e-9:print('DEGENERATE',node['name'],(area<1e-9).sum(),tri[area.argmin()])
            if node['name']=='arcade_Screen':
                uv=read(p['attributes']['TEXCOORD_0'])
                assert np.allclose(uv.min(0),0,atol=1e-6) and np.allclose(uv.max(0),1)
                assert doc['materials'][p['material']]['name']=='screen'
            tris+=doc['accessors'][p['indices']]['count']//3
    points=np.vstack(bounds)
    print('Bounds',name,points.min(0),points.max(0),np.ptp(points,axis=0))
    assert abs(points[:,[0,2]]).max()<=1.45 and abs(points[:,1].min())<1e-6
    assert tris<=dict(arcade=4000,claw_machine=12000)[name] and len(doc['materials'])<=10
    print('GLB',name,tris,len(doc['materials']),flush=True)


scene.render.engine='CYCLES'
scene.cycles.samples=28
scene.cycles.use_denoising=True
scene.cycles.max_bounces=4
scene.cycles.transparent_max_bounces=12
scene.cycles.min_transparent_bounces=12
# Render-only premultiplied blend, with no random opaque samples in Cycles.
tree=materials['glass'].node_tree
clear=tree.nodes.new('ShaderNodeBsdfTransparent')
clear.inputs['Color'].default_value=(.927,.927,.927,1)
tint=tree.nodes.new('ShaderNodeEmission')
tint.inputs['Color'].default_value=(.4,.76,.91,1)
tint.inputs['Strength'].default_value=.073
add=tree.nodes.new('ShaderNodeAddShader')
tree.links.new(clear.outputs[0],add.inputs[0])
tree.links.new(tint.outputs[0],add.inputs[1])
tree.links.new(add.outputs[0],tree.nodes.get('Material Output').inputs[0])
scene.render.resolution_percentage=100
scene.render.film_transparent=True
scene.render.image_settings.color_mode='RGBA'
scene.world=b.data.worlds.new('studio')
scene.world.color=(1.04,1.04,1.04)
scene.view_settings.view_transform='Standard'
for pos,energy in [((-6,-6,9),810),((5,-6,4),490),((2,5,6),360)]:
    b.ops.object.light_add(type='AREA',location=pos)
    light=b.context.object
    light.data.energy=energy
    light.data.shape='DISK'
    light.data.size=7
    light.rotation_euler=(Vector((0,0,1.6))-light.location).to_track_quat('-Z','Y').to_euler()
b.ops.object.camera_add()
cam=scene.camera=b.context.object
cam.data.type='ORTHO'
def view(path,names,offset,w,h,pad):
    points=[]
    for name,obs in groups.items():
        for ob in obs:
            ob.hide_render=name not in names
            if not ob.hide_render and ob.type=='MESH':
                points.extend(ob.matrix_world@v.co for v in ob.data.vertices)
    rot=Vector(offset).to_track_quat('Z','Y')
    cam.rotation_euler=rot.to_euler()
    ranges=[(min(a),max(a)) for a in zip(*(rot.inverted()@p for p in points))]
    cam.location=rot@Vector([sum(q)/2 for q in ranges])+Vector(offset).normalized()*30
    cam.data.ortho_scale=max((r-l)*max(w,h)/size for (l,r),size in zip(ranges,(w,h)))*pad
    scene.render.resolution_x=w
    scene.render.resolution_y=h
    scene.render.filepath=str(path)
    b.ops.render.render(write_still=True)
icon=(-.5,-.866,.39)
for name in groups:
    if not claw_only or name=='claw_machine':
        view(root/'art/blender_ui'/(name+'.png'),[name],icon,320,320,1.1)
for label,s in [('side',1),('left',-1)]:
    view(prev/(label+'.png'),['claw_machine'],(s,0,0),480,620,1.09)
groups['arcade'][0].location.x=-1.54
groups['claw_machine'][0].location.x=1.54
b.context.view_layer.update()
for label,offset in [('angle',(.55,-1,.369)),('back',(-.55,1,.49)),('front',(0,-1,0))]:
    if label=='angle':
        groups['arcade'][0].location.x=-2.07
    else:groups['arcade'][0].location.x=-1.54
    b.context.view_layer.update()
    view(prev/(label+'.png'),groups,offset,900,620,1.09)
for name,x in [('warmer',-4.62),('slush_counter',4.62),('recycling_station',7.7)]:
    b.ops.import_scene.gltf(filepath=str(out/(name+'.glb')))
    groups[name]=list(b.context.selected_objects)
    for ob in groups[name]:
        if not ob.parent:ob.location.x+=x
b.context.view_layer.update()
view(prev/'lineup.png',groups,(-.32,-1,.39),1500,600,1.05)






