"""Run with Blender 5 in background. Coordinates here are (X, road Z, height)."""
import bpy, bmesh, math, json, struct
from math import sin, cos, pi
from mathutils import Vector
from pathlib import Path

root = Path(__file__).resolve().parents[1]
out = root / 'shop3d/models/transit'
out.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
mint, light, deep, cream, white = '5fb795','82cbae','408978','f3e3bf','fff4dc'
wood, dark, metal, glass = 'c38251','8e5032','938878','glass'
colors = []
parts = []

def coord(p):
    x,z,h = p
    return Vector((x,-z,h))

def solid(v,f,c,b=0,n=2,smooth=False,hide=None):
    bm=bmesh.new()
    vs=[bm.verts.new(coord(p)) for p in v]
    for face in f:
        bm.faces.new([vs[i] for i in face])
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    if b:
        bmesh.ops.bevel(bm,geom=list(bm.edges),offset=b,segments=n,affect='EDGES')
    bm.normal_update()
    assert bm.calc_volume(signed=True)>0
    bm.verts.index_update()
    faces=[]
    for q in bm.faces:
        if hide and hide(q): continue
        faces.append(([a.index for a in q.verts],smooth and len(q.verts)==4))
    parts.append(([a.co.copy() for a in bm.verts],faces,c))
    if c!=glass and c not in colors: colors.append(c)
    bm.free()

def loft(rows,c,**kw):
    k=len(rows[0])
    f=[list(range(k)),list(range(-k,0))]
    for j in range(len(rows)-1):
        for i in range(k):
            a=j*k+i
            b=j*k+(i+1)%k
            f.append([a,b,b+k,a+k])
    solid(sum(rows,[]),f,c,**kw)

def bottom(q):
    return q.normal.z<-.999

def box(x,z,h,w,d,t,c,b=0,n=2,cut=False):
    loft([[(x+i*w/2,z+j*d/2,h+k*t/2) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
          for k in (-1,1)],c,b=b,n=n,hide=bottom if cut else None)

def rod(a,b,r,c,N=12,cut=False):
    a,b=Vector(a),Vector(b)
    axis=(b-a).normalized()
    u=axis.orthogonal().normalized()*r
    v=axis.cross(u)
    loft([[p+u*cos(i*2*pi/N)+v*sin(i*2*pi/N) for i in range(N)] for p in (a,b)],
         c,smooth=True,hide=bottom if cut else None)

def rounded(w,t,r,N=2):
    return [(i*(w/2-r)+r*cos(a),j*(t/2-r)+r*sin(a))
            for k,(i,j) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)])
            for l in range(N+1) for a in [(k+l/N)*pi/2]]

def panel(x,z,h,w,d,t,c,r):
    loft([[(x+i,z+y,h+j) for i,j in rounded(w,t,r,4)] for y in (-d/2,d/2)],c,smooth=True)

def sign(train):
    H=4.6 if train else 4.4
    h=H-.74
    for lo,hi,r,c in [(0,.13,.36,light),(.13,.63,.17,mint),(.63,h,.103,cream)]:
        rod((0,0,lo),(0,0,hi),r,c,20,True)
    rod((0,-.14,h),(0,.14,h),.74,mint,40)
    for s in (-1,1):
        def disk(x,y,r,z,c,N=24):
            rod((x,s*z,y),(x,s*(z+.022),y),r,c,N)
        disk(0,h,.656,.136,cream,40)
        panel(0,s*.164,h+.06,.63,.024,.735,deep,.134)
        panel(0,s*.18,h+.125,.486,.016,.26,white,.04)
        panel(0,s*.18,h+.335,.31,.016,.048,white,.021)
        for i in (-1,1):
            disk(i*.19,h-.154,.046,.177,white,12)
            if train:
                rod((i*.18,s*.167,h-.26),(i*.32,s*.167,h-.457),.034,deep,8)
            else:
                panel(i*.206,s*.16,h-.324,.094,.033,.168,deep,.043)
                panel(i*.383,s*.16,h+.114,.061,.033,.193,deep,.03)
        if train: box(0,s*.166,h-.38,.506,.03,.043,deep)

def shelter():
    for x in (-3.88,3.88):
        for z in (-1.18,1.04):
            box(x,z,1.86,.265,.265,3.72,mint,.036,cut=True)
        for h in (.37,3.27):
            box(x,-.07,h,.17,2.12,.18,light,.025)
        box(x,-.07,1.82,.047,2.09,2.84,glass)
    for h in (.37,3.51):
        box(0,-1.18,h,7.62,.18,.19,mint,.026)
    box(0,-1.18,1.94,7.56,.045,3.1,glass)
    box(0,-.02,3.71,8.4,2.96,.32,mint,.104,3)
    # Barrel roof with a flat crown and quarter-circle shoulders
    def profile(r):
        return [(s*(.57+r*cos(a)),3.77+r*sin(a)) for s in (-1,1)
                for i in range(9) for a in [(i if s<0 else 8-i)*pi/16]]
    loft([[(x,z,h) for z,h in profile(.845)] for x in (-4,4)],cream,smooth=True)
    for x in (-4,-1.335,1.335,4):
        loft([[(x+dx,s*(.57+(.825+dr)*cos(a)),3.77+(.825+dr)*sin(a))
               for dx,dr in rounded(.29,.21,.04)] for s in (-1,1)
               for i in range(9) for a in [(i if s<0 else 8-i)*pi/16]],mint,smooth=True)
    for x in (-2.24,2.24):
        for z in (-.815,.014):
            box(x,z,.38,.255,.22,.76,dark,.036,cut=True)
        box(x,-.4,.626,.26,1.07,.17,dark,.025)
    for i in range(4):
        box(-.28,-.89+i*.326,.792,5.57,.319,.216,[wood,'b97747'][i%2],.04)
    board_start=len(parts)
    panel(1.86,-1.064,2.459,2.11,.173,1.942,deep,.165)
    panel(1.86,-.962,2.46,1.88,.052,1.706,white,.09)
    for y,c,k in [(2.94,'e9a846',1.52),(2.72,'588ba4',1.97),(2.49,mint,2.32)]:
        for a,b in [((1.14,y),(k,y)),((k,y),(k,y-.32)),((k,y-.32),(2.59,y-.32))]:
            rod((a[0],-.903,a[1]),(b[0],-.903,b[1]),.032,c,8)
        for x,h in [(1.14,y),(k,y),(2.59,y-.32)]:
            rod((x,-.934,h),(x,-.861,h),.067,c,10)
            rod((x,-.862,h),(x,-.855,h),.033,white,8)
    for x,c in [(1.24,'e9a846'),(1.81,mint),(2.38,'588ba4')]:
        panel(x,-.917,1.88,.417,.04,.094,c,.04)
    for verts,_,_ in parts[board_start:]:
        for v in verts:
            v.z-=.32
 
def station():
    # At grade the clear opening is [-2.4,2.4] x [-3.9,4.5].
    for s in (-1,1):
        box(s*2.7,.25,.565,.6,8.5,1.19,mint,.081,cut=True)
        box(s*2.7,.15,-2.155,.6,8.7,4.29,'ae9f87',cut=True)
        # Tiles stop below each corresponding tread.
        for i in range(14):
            for j in range(i//2+1):
                box(s*2.403,4.2-.6*i,-.3-.6*j,.032,.586,.586,
                    ['e7d5b6','dac6a7','efddbf'][(i+j*2)%3],cut=True)
        for i in range(6):
            box(s*2.7,-4.14+i*1.61,1.46,.22,.22,.69,cream,.026)
        # Rounded elbow over front post
        path=[(-4.25,1.88,0)]+[(3.79+.38*sin(a),1.5+.38*cos(a),a)
              for i in range(7) for a in [i*pi/12]]+[(4.17,1.12,pi/2)]
        loft([[(s*2.7+x,z+y*sin(a),h+y*cos(a)) for x,y in rounded(.406,.354,.07)]
              for z,h,a in path],cream,smooth=True)
        for z in (-4.1,3.52):
            box(s*2.7,z,2.72,.31,.31,1.6,cream,.045)
        box(s*2.7,-.29,3.52,.48,8.18,.265,mint,.063)
    box(0,-4.2,.564,5.72,.6,1.188,mint,.08,cut=True)
    for x in (-1.52,0,1.52):
        box(x,-4.14,1.46,.22,.22,.69,cream,.025)
    box(0,-4.14,1.88,5.725,.423,.354,cream,.068)
    box(0,-4.1,2.72,.26,.26,1.58,cream,.035)
    box(0,-4.1,3.52,5.56,.329,.272,mint,.063)
    box(0,-4.1,2.73,5.4,.044,1.446,glass)
    # Circular canopy, one layer of glass between three ribs
    def canopy(z,section,c):
        loft([[((3.45+r)*sin(a),z+d,1.425+(3.45+r)*cos(a))
              for d,r in section] for i in range(25) for a in [(i-12)*.918/12]],c,smooth=True)
    canopy(-.29,[(-3.81,-.028),(3.81,-.028),(3.81,.028),(-3.81,.028)],glass)
    for z in (-4.1,-.29,3.52):
        canopy(z,rounded(.346,.25,.052),cream)
    box(0,4.49,-.157,4.8,.02,.314,'c8b79e',cut=True)
    for i in range(14):
        y=-.3*(i+1)
        box(0,4.1935-i*.6-(.011 if i==0 else 0),y-.246,4.8,.591 if i==0 else .613,.492,'c8b79e',.018,1,True)
        box(0,4.422-i*.6,y-.017,4.76,.091,.042,'ede0c7',.012,1)
    box(0,-4.2,-2.155,4.81,.6,4.29,'302f35',cut=True)
    box(0,-3.86,-2.1,4.8,.09,4.2,'423e40',cut=True)
    for x in (-2.18,0,2.18):
        def rail(z):
            return (x,z,.82+(z-4.2)*.5)
        rod(rail(4.22),rail(-3.87),.073,metal)
        for i in (0,4,8,12):
            z=4.2-i*.6
            if x:
                rod((x,z,rail(z)[2]-.04),(math.copysign(2.54,x),z,rail(z)[2]-.04),.052,metal)
            else:
                rod((0,z,-.3*(i+1)-.05),rail(z),.064,metal)
        if x: rod(rail(4.22),(math.copysign(2.54,x),4.22,.83),.073,metal)

def material(name):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    tree=m.node_tree
    p=tree.nodes.get('Principled BSDF')
    if name==glass:
        p.inputs['Base Color'].default_value=(.42,.74,.87,1)
        p.inputs['Alpha'].default_value=.28
        p.inputs['Roughness'].default_value=.23
        m.surface_render_method='BLENDED'
    else:
        im=bpy.data.images.new('palette',len(colors)*4,4)
        im.pixels=sum([([int(c[i:i+2],16)/255 for i in (0,2,4)]+[1])*4 for c in colors],[])*4
        im.pack()
        t=tree.nodes.new('ShaderNodeTexImage')
        t.image=im
        t.interpolation='Closest'
        tree.links.new(t.outputs[0],p.inputs['Base Color'])
    return m

def mesh(name,data,mats,offset):
    v,f,info=[],[],[]
    for verts,faces,c in data:
        for face,smooth in faces:
            f.append([a+len(v) for a in face])
            info.append((c,smooth))
        v.extend(verts)
    me=bpy.data.meshes.new(name)
    me.from_pydata(v,[],f)
    me.update()
    for m in mats: me.materials.append(m)
    uv=me.uv_layers.new(name='UVMap')
    for q,(c,smooth) in zip(me.polygons,info):
        q.material_index=int(c==glass)
        q.use_smooth=smooth
        if c!=glass:
            for l in q.loop_indices: uv.data[l].uv=((colors.index(c)+.5)/len(colors),.5)
    ob=bpy.data.objects.new(name,me)
    scene.collection.objects.link(ob)
    ob.location=coord(offset)
    return ob

def build(train):
    parts.clear()
    colors.clear()
    (station if train else shelter)()
    body=parts.copy()
    parts.clear()
    sign(train)
    mats=[material('tiles' if train else 'paint'),glazing]
    main=mesh('입구' if train else '쉼터',body,mats,(0,0,0))
    mark=mesh('표지판',parts,mats[:1],(3.94,4.01,0) if train else (4.93,1.65,0))
    bpy.ops.object.select_all(action='DESELECT')
    for o in (main,mark): o.select_set(True)
    path=out/('subway.glb' if train else 'bus_stop.glb')
    bpy.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_format='GLB',
                              export_vertex_color='NONE',export_yup=True)
    raw=path.read_bytes()
    doc=json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
    acc=doc['accessors']
    tris=0
    for m in doc['meshes']:
        for p in m['primitives']:
            assert 'COLOR_0' not in p['attributes']
            a=acc[p['attributes']['POSITION']]
            print(m['name'],a['min'],a['max'])
            tris+=acc[p['indices']]['count']//3
    print(path.name,tris,len(doc['materials']),[a['name'] for a in doc['nodes']],flush=True)
    g=next(m for m in doc['materials'] if m['name']=='glass')
    assert abs(g['pbrMetallicRoughness']['baseColorFactor'][3]-.28)<1e-6
    assert g['alphaMode']=='BLEND' and len(doc['images'])==1
    assert tris<=(12000 if train else 9000)
    return main,mark

glazing=material(glass)
bus=build(False)
bus[1].data.name='bus_sign'
bus[1].name="bus_sign"
sub=build(True)
scene.render.engine='CYCLES'
scene.cycles.samples=10
scene.cycles.use_denoising=True
scene.world=bpy.data.worlds.new('Sky')
scene.world.use_nodes=True
bg=scene.world.node_tree.nodes.get('Background')
bg.inputs[0].default_value=(.83,.88,.94,1)
bg.inputs[1].default_value=0.91
# Preview pavement only, outside the exported scene
pavement=bpy.data.materials.new('ground')
pavement.use_nodes=True
pavement.node_tree.nodes.get("Principled BSDF").inputs[0].default_value=(.47,.43,.38,1)
for x,z,w,d in [(-23.725,0,52.55,110),(33.35,0,52,110),(4.95,29.5,4.8,50),(4.95,-28.9,4.8,50)]:
    bpy.ops.mesh.primitive_plane_add(size=1,location=coord((x,z,0)))
    plane=bpy.context.object
    plane.scale=(w,d,1)
    plane.data.materials.append(pavement)
scene.view_settings.view_transform='Khronos PBR Neutral'
scene.render.resolution_x=1440
scene.render.resolution_y=810
scene.render.resolution_percentage=100
scene.render.use_file_extension=True
for o in bus: o.location+=coord((-6.35,-.6,0))
for o in sub: o.location+=coord((4.95,0,0))
bpy.ops.object.light_add(type='SUN',location=(0,0,12))
sun=bpy.context.object
sun.data.energy=2.2
sun.data.angle=.42
bpy.ops.object.camera_add()
cam=scene.camera=bpy.context.object
cam.data.type='ORTHO'
cam.data.ortho_scale=24
for side,label in [(1,'front'),(-1,'back')]:
    aim=coord((0,0,2.35))
    vec=coord((-.48,side,.45 if side==1 else .78))
    cam.location=aim+vec*20
    cam.rotation_euler=(-vec).to_track_quat('-Z','Y').to_euler()
    sun.rotation_euler=(-coord((.5,side,1.5))).to_track_quat('-Z','Y').to_euler()
    scene.render.filepath=str(root/'.godot'/('transit_'+label+'.png'))
    bpy.ops.render.render(write_still=True)

