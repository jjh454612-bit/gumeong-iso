"""Blender 5: blender -b --factory-startup -P tools/build_promo_props.py
Design coordinates: glTF +Y up, +Z toward camera.
"""
from contextlib import contextmanager
from mathutils import Matrix
import bpy, math, json, struct
from math import sin, cos, pi
from mathutils import Vector as V
from pathlib import Path
import numpy as np

root = Path(__file__).resolve().parents[1]

out = root / 'promo/things'
out.mkdir(parents=True,exist_ok=True)
(root/'.godot').mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
frame = Matrix.Identity(4)

@contextmanager
def at(x=0,y=0,z=0,yaw=0,pitch=0):
    global frame
    old = frame
    frame = old @ Matrix.Translation((x,y,z)) @ Matrix.Rotation(math.radians(yaw),4,'Y') @ Matrix.Rotation(math.radians(pitch),4,'X')
    try:
        yield
    finally:
        frame = old

def xyz(p):
    x,y,z = frame @ V(p)
    return x,-z,y

gold, light, honey = 'F58B10','FFD253','B94C06'
navy, ink, denim = '0B1534','060B1D','1A305B'
silver, ice, steel = '8EA5C1','D8E6F6','3C506D'
cream, pearl = 'FFE3AF','FFF5D9'
sides = (-1,1)
verts, faces, colors = [], [], []
specs = {}
def ring(points):
    start = len(verts)
    verts.extend(map(xyz,points))
    return list(range(start,len(verts)))

def face(ids,c):
    faces.append(ids)
    colors.append(c)

def bridge(a,b,c,skip=()):
    for i in range(len(a)):
        if i in skip: continue
        j = (i+1)%len(a)
        face([a[i],a[j],b[j],b[i]],c)

def sweep(rows,c,caps=(True,True),skip=()):
    a = ring(rows[0])
    if caps[0]: face(a[::-1],c)
    for row in rows[1:]:
        b = ring(row)
        bridge(a,b,c,skip)
        a = b
    if caps[1]: face(a,c)


def outline(w,d,r):
    for i,(u,v) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]):
        for j in range(5):
            a = (i+j/4)*pi/2
            yield u*(w/2-r)+r*cos(a),v*(d/2-r)+r*sin(a)

def row(w,d,r,y,slope=0):
    return [(u,y+slope*v,-v) for u,v in outline(w,d,r)]

def box(x,y,z,w,h,d,c,r=.04,b=.015):
    b = min(b,h*.48,r*.96)
    rows = []
    for sign in sides:
        for n in range(4):
            a = (n if sign==1 else 3-n)*pi/6
            t = b*(1-cos(a))
            rows.append(row(w-2*t,d-2*t,r-t,sign*(h/2-b+b*sin(a))))
    with at(x,y,z):
        sweep(rows,c)

def tray(w,d,h,r,t,c,slope=0):
    # Continuous shell, rounded lip and recessed floor.
    b = t*.32
    sweep([row(w-2*b,d-2*b,r-b,0),row(w,d,r,b),
           row(w,d,r,h-b,slope),row(w-2*b,d-2*b,r-b,h,slope),
           row(w-2*t+2*b,d-2*t+2*b,r-t+b,h,slope),
           row(w-2*t,d-2*t,r-t,h-b,slope),row(w-2*t,d-2*t,r-t,t)],c)

def oval(x,y,z,w,h,d,c):
    sweep([[(x+w*cos(a)*cos(k*pi/8),y+h*sin(a),z-d*cos(a)*sin(k*pi/8))
            for k in range(16)] for a in [i*pi/10 for i in range(-4,5)]],c)

def tube(path,r,c,axis=(0,0,1),depth=None,closed=False):
    pts = list(map(V,path))
    rows = []
    for i,p in enumerate(pts):
        t = (pts[(i+1)%len(pts) if closed else min(i+1,len(pts)-1)]-
             pts[i-1 if closed else max(0,i-1)]).normalized()
        u = V(axis).cross(t).normalized()
        v = t.cross(u)
        rows.append([p+u*r*cos(k*pi/6)+v*(depth or r)*sin(k*pi/6) for k in range(12)])
    if closed:
        first = prev = ring(rows[0])
        for points in rows[1:]:
            nxt = ring(points)
            bridge(prev,nxt,c)
            prev = nxt
        bridge(prev,first,c)
    else:
        sweep(rows,c)

def paw(size,c):
    oval(0,-.19*size,0,.34*size,.245*size,.069*size,c)
    for s in sides:
        for x,y in [(.143,.305),(.395,.117)]:
            oval(s*x*size,y*size,0,.114*size,.155*size,.065*size,c)

def bundle():
    for i in range(4):
        box(0,.036+i*.072,0,.922,.072,.56,'45AE65' if i%2 else '32945A',.046,.009)
    box(0,.295,0,.93,.024,.57,'11713F',.043,.009)
    box(0,.308,0,.825,.006,.475,'5ACC79',.032,.002)
    box(0,.155,0,.196,.318,.582,cream,.019,.012)
    for s in sides:
        box(.071*s,.156,0,.015,.32,.585,gold,.005,.004)

def coin(top):
    def disk(r,y):
        return [(r*cos(i*pi/16),y,-r*sin(i*pi/16)) for i in range(32)]
    sweep([disk(r,y) for r,y in [(.197,0),(.218,.012),(.222,.026),(.222,.08),
                                 (.213,.096),(.195,.1),(.179,.1),(.17,.079)]],gold)
    if top:
        sweep([disk(.171,.078),disk(.171,.081)],'D36308')
        with at(y=.081,pitch=-90):
            paw(.278,light)

def briefcase():
    tray(3.18,1.59,.398,.18,.095,silver,.119)
    box(0,.117,0,2.98,.044,1.39,navy,.091)
    with at(y=.45,z=-.799,pitch=-20):
        box(0,.796,0,3.18,1.59,.216,silver,.106,.104)
        box(0,.796,.1,3.08,1.495,.067,ice,.033,.031)
        box(0,.796,.133,2.963,1.395,.055,ink,.027,.025)
        box(0,.796,.157,2.91,1.34,.082,navy,.04,.04)
        tube([(u,.796+v,.198) for u,v in outline(2.75,1.19,.105)],.012,denim,closed=True)
        for j in range(3):
            for i in range(5-j%2):
                oval((i-2+.5*(j%2))*.55,.796+.31*(j-1),.198,.038,.038,.016,denim)
    for s in sides:
        tube([(s*.81,.47,-.739),(s*1.21,.47,-.739)],.075,steel)
        x = s*.992
        box(x,.189,.801,.282,.257,.082,honey,.04,.038)
        box(x,.21,.835,.25,.216,.071,gold,.035,.033)
        box(x,.253,.876,.186,.085,.037,light,.018)
        oval(x,.157,.873,.029,.03,.009,ink)
        box(s*.41,.17,.817,.18,.186,.125,steel,.057,.041)
        box(s*.41,.17,.889,.131,.14,.084,ice,.04,.033)
    tube([(-.41,.174,.91),(-.41,.143,1.003),(-.38,.118,1.064),(-.31,.108,1.094),
          (.31,.108,1.094),(.38,.118,1.064),(.41,.143,1.003),(.41,.174,.91)],.071,ink,(0,1,0))
    for x in (-.963,0,.963):
        for z in (-.31,.31):
            with at(x,.139,z):
                bundle()
    for x,z,a in [(-.593,-.097,-18),(.555,.03,23)]:
        with at(x,.457,z,a):
            bundle()
    for x,z,n in [(1.43,1.08,5),(1.88,.756,8),(1.955,1.278,3),(1.11,1.45,1),(1.572,1.553,1)]:
        for i in range(n):
            with at(x,i*.1,z):
                coin(i==n-1)

def bag(w,h,d,c,cord,paper):
    tray(w,d,h,.087,.045,c)
    for s in sides:
        z = s*d/2
        for u in sides:
            oval(u*w*.226,h-.139,z,.068,.068,.023,gold)
        tube([(w*.226*cos(i*pi/24),h-.139+w*.436*sin(i*pi/24),
               z+s*(.012+.044*sin(i*pi/24))) for i in range(25)],.035,cord)
    with at(y=h*.59,z=d/2):
        paw(.295*w,gold)
    # Folded tissue fans held by the inner packing.
    box(0,h-.22,0,w-.12,.19,d-.13,paper,.057)
    for j in range(3):
        rows = []
        for t in (0,1):
            points = []
            for i in range(13):
                u = i/12
                x = ((j-1)*(.26+.044*t)+(u-.5)*(.157+.186*t))*w
                y = h-.171+t*(.171+w*(.055+.109*sin(pi*u)+.028*cos(i*1.5+j)+.037*(j==1)))
                z = (.038 if j!=1 else -.106)+.047*sin(i*1.5+j)*t
                points.append((x,y,z))
            rows.append(points)
        sweep([[(x,y,z+offset) for (x,y,z),offset in
                ((low,-.009),(high,-.009),(high,.009),(low,.009))]
               for low,high in zip(*rows)],paper if j!=1 else pearl)

def gift():
    box(0,.316,0,1.08,.632,.886,cream,.084,.046)
    box(0,.677,0,1.135,.18,.933,pearl,.087,.04)
    for w,d in [(1.09,.16),(.165,.9)]:
        box(0,.304,0,w,.606,d,gold,.034,.019)
    for w,d in [(1.147,.167),(.171,.95)]:
        box(0,.683,0,w,.191,d,gold,.041,.032)
    for s in sides:
        tube([(s*(.207+.16*cos(a)),.905+.063*cos(a)+.098*sin(a),0)
              for a in [i*pi/16 for i in range(32)]],.024,gold,depth=.104,closed=True)
        with at(y=.807,yaw=s*45):
            tube([(0,.05,0),(0,.029,.175),(0,-.021,.35),(0,-.022,.446)],.018,gold,(1,0,0),.064)
    box(0,.883,0,.193,.178,.26,light,.084,.069)

def jewellery():
    box(0,.142,0,.86,.284,.674,navy,.137,.081)
    box(0,.253,0,.845,.03,.66,gold,.128,.012)
    box(0,.286,0,.763,.087,.581,ink,.11,.041)
    with at(0,.24,-.304,pitch=-18):
        box(0,.327,0,.86,.674,.162,navy,.08,.078)
        box(0,.335,.073,.744,.542,.079,denim,.039,.036)
    tube([(.171*cos(i*pi/24),.469+.171*sin(i*pi/24),.043) for i in range(48)],
         .036,gold,depth=.049,closed=True)
    oval(0,.655,.043,.098,.05,.086,gold)
    sweep([[(r*cos(i*pi/4),y,.043-r*sin(i*pi/4)) for i in range(8)]
           for r,y in [(.052,.661),(.117,.731),(.072,.788)]],'8DEAFF')

def shopping():
    with at(-.563,0,-.38,9):
        bag(1.826,2.239,.823,cream,'794224','FFA296')
    with at(1.26,0,-.27,-13):
        bag(1.422,1.823,.712,'078981','073B43','73DFCD')
    with at(-1.565,0,.686,14):
        bag(1.119,1.265,.641,'FE5357','9E182D','FFB498')
    with at(.114,0,.872,-11):
        gift()
    with at(1.28,0,.843,-6):
        jewellery()

def save(name):
    coords = np.array(verts)
    lo,hi = coords.min(0),coords.max(0)
    assert abs(lo[2]) < 1e-6
    verts[:] = (coords-[(lo[0]+hi[0])/2,(lo[1]+hi[1])/2,lo[2]])*(4/(hi[0]-lo[0]))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    assert not mesh.validate(),name
    attr = mesh.color_attributes.new(name='Color',type='BYTE_COLOR',domain='CORNER')
    for f,c in zip(mesh.polygons,colors):
        rgb = [v/255 for v in bytes.fromhex(c)]
        for i in f.loop_indices: attr.data[i].color = (*rgb,1)   # 게임이 정점 색을 그대로 그리므로 변환하지 않는다
    mat = bpy.data.materials.new('WorksPaint')
    mat.diffuse_color = (1,1,1,1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value = (1,1,1,1)
    shader.inputs['Roughness'].default_value = .8
    mat.metallic = 0
    mesh.materials.append(mat)
    ob = bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(ob)
    ob.select_set(True)
    path = out/(name+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_vertex_color='ACTIVE',
        export_yup=True,export_animations=False,export_texcoords=False)
    bpy.data.objects.remove(ob,do_unlink=True)
    data = path.read_bytes()
    doc = json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
    assert len(doc['meshes'])==len(doc['materials'])==1
    p, = doc['meshes'][0]['primitives']
    assert 'COLOR_0' in p['attributes']
    tris = doc['accessors'][p['indices']]['count']//3
    pos = doc['accessors'][p['attributes']['POSITION']]
    extent = np.subtract(pos['max'],pos['min'])
    print('RESULT',name,extent.round(4),tris,len(data),doc["materials"][0]["pbrMetallicRoughness"].get("roughnessFactor"),flush=True)
    assert np.isclose(extent[0],4) and abs(pos['min'][1])<1e-6
    assert np.allclose(np.add(pos['max'],pos['min'])[[0,2]],0,atol=1e-6)
    verts.clear()
    faces.clear()
    colors.clear()
    return path

def preview(path,letter):
    bpy.ops.import_scene.gltf(filepath=str(path))
    ob, = [o for o in bpy.context.selected_objects if o.type=='MESH']
    assert len(ob.data.materials)==1 and ob.data.color_attributes
    a = pi/10
    heights = [v.co.z*cos(a)+v.co.y*sin(a) for v in ob.data.vertices]
    center = (min(heights)+max(heights))/2/cos(a)
    scene.camera.location = (0,-10*cos(a),center+10*sin(a))
    scene.render.resolution_x = 960
    scene.render.resolution_y = round(960*(max(heights)-min(heights)+.5)/4.5)
    scene.render.filepath = str(root/f'.godot/props_{letter}.png')
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(ob,do_unlink=True)

briefcase()
case_path = save('briefcase')
shopping()
shop_path = save('shopping')
bpy.ops.object.camera_add(rotation=(pi*.4,0,0))
scene.camera = bpy.context.object
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 4.5
scene.world = bpy.data.worlds.new('Studio')
scene.world.use_nodes=True
scene.world.node_tree.nodes.get('Background').inputs[0].default_value=(.68,.68,.68,1)
for direction,power in [((-5,-7,10),1.85),((4,2,6),1.2)]:
    bpy.ops.object.light_add(type='SUN')
    lamp = bpy.context.object
    lamp.rotation_euler = V(direction).to_track_quat('Z','Y').to_euler()
    lamp.data.energy = power
    lamp.data.angle = .32
scene.render.engine='CYCLES'
scene.cycles.samples=10
scene.cycles.use_denoising=True

scene.render.resolution_percentage=100
scene.view_settings.view_transform='Standard'
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.0001))
floor = bpy.data.materials.new('Studio floor')
floor.use_nodes = True
floor.node_tree.nodes.get('Principled BSDF').inputs[0].default_value=(.215,.265,.345,1)
scene.view_settings.exposure = -.48
bpy.context.object.data.materials.append(floor)
preview(case_path,'a')
preview(shop_path,'b')
