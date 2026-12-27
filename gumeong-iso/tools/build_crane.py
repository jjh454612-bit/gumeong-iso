"""Blender 5: blender -b --factory-startup -P tools/build_crane.py
All design coordinates below are in glTF metres (+Y up, +Z jib).
"""
import bpy, math, json, struct
from math import sin, cos, pi
from mathutils import Vector as V
from pathlib import Path
import numpy as np

root = Path(__file__).resolve().parents[1]
out = root / 'shop3d/models/works'
sheet = root / '.godot/crane_sheet.png'
sheet.parent.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
def xyz(p):
    x,y,z = p
    return (x,-z,y)

gold, sun, amber = 'FFB73C','FFCB57','DF8C2D'
sea, aqua, dark = '47A8A4','64C3BC','286668'
glass, shine, rope = '77DDDF','C0F3EE','BB8251'
gray, steel, iron = 'ABA79F','89999C','596B70'
cream, sand, brick, wood = 'F7E6C4','DCC6A4','E68450','BD8046'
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

def rect(w,h,r=0):
    a,b = w/2,h/2
    if not r: return [(-a,-b),(a,-b),(a,b),(-a,b)]
    return [(-a+r,-b),(a-r,-b),(a,-b+r),(a,b-r),
            (a-r,b),(-a+r,b),(-a,b-r),(-a,-b+r)]

def profile(axis,lo,hi,points,c,bevel=0,caps=(True,True),skip=()):
    # CCW on YZ, ZX or XY. Offset the end rings along polygon bisectors.
    pts = list(map(V,points))
    if sum(p.x*q.y-q.x*p.y for p,q in zip(pts,pts[1:]+pts[:1]))<0:
        pts.reverse()
    def row(t,d):
        result = []
        for i,p in enumerate(pts):
            u = (p-pts[i-1]).normalized()
            v = (pts[(i+1)%len(pts)]-p).normalized()
            a,b = p+V((-u.y-v.y,u.x+v.x))*d/(1+u.dot(v))
            result.append(((t,a,b),(b,t,a),(a,b,t))[axis])
        return result
    rows = [row(lo+bevel,0),row(hi-bevel,0)]
    if bevel: rows = [row(lo,bevel)]+rows+[row(hi,bevel)]
    sweep(rows,c,caps,skip)

def box(x,y,z,w,h,d,c,r=0,b=0,axis=1,**kw):
    t,u,v = [(x,y,z),(y,z,x),(z,x,y)][axis]
    l,a,e = [(w,h,d),(h,d,w),(d,w,h)][axis]
    profile(axis,t-l/2,t+l/2,[(u+i,v+j) for i,j in rect(a,e,r)],c,b,**kw)

def bar(p,q,w,c,h=None,n=0,caps=(False,False),cut=0):
    k = (V(q)-V(p)).normalized()
    i = V((1,0,0)) if abs(k.x)<.9 else V((0,0,1))
    j = k.cross(i).normalized()
    i = j.cross(k)
    poly = [(w*.5*cos(2*pi*a/n),w*.5*sin(2*pi*a/n)) for a in range(n)] if n else rect(w,h or w,cut)
    sweep([[V(t)+i*x+j*y for x,y in poly] for t in (p,q)],c,caps)

def save(name,dims,limit=700):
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
    assert tris<=limit and np.allclose(extent,dims,atol=.001),name
    specs[name] = path
    verts.clear()
    faces.clear()
    colors.clear()

# Stabilizers
for s in sides:
    for t in sides:
        box(s*1.79,.21,t*1.79,1.42,.42,1.42,sea,.14,.065)
foot = [(1.05,1.75),(1.27,2.26),(2.06,2.26),(2.26,2.06),(2.26,1.27),(1.75,1.05)]
poly = []
for _ in range(4):
    poly.extend(foot)
    foot = [(y,-x) for x,y in foot]
profile(1,.42,1.18,poly,gold,.115)
box(0,1.44,0,2.68,.52,2.68,sea,.14,.065,caps=(False,True))
save('CraneBase',(5,1.7,5))

H = 3.405
for s in sides:
    for t in sides:
        box(.82*s,H/2,.82*t,.36,H,.36,gold,.046,caps=(False,False))
    for swap in (False,True):
        def pt(x,y): return (.82*s,y,x) if swap else (x,y,.82*s)
        # Two continuous X profiles, no crossing coplanar bars.
        for level in (0,H/2):
            mid = level+H/4+.078
            bar(pt(-.66,level+.085),pt(.66,level+.085),.16,sun)
            outline = [(-.65,-.772),(0,-.134),(.65,-.772),(.65,-.508),(.134,0),(.65,.508),
                       (.65,.768),(0,.134),(-.65,.768),(-.65,.508),(-.134,0),(-.65,-.508)]
            profile(0 if swap else 2,.82*s-.092,.82*s+.092,
                    [(mid+y,x) if swap else (x,mid+y) for x,y in outline],gold,
                    skip=(2,5,8,11))
save('CraneMast',(2,H,2),500)

# Slewing platform and cab
box(0,.28,0,2.7,.56,2.7,sea,.13,.065)
box(0,.91,0,2.22,.7,2.32,amber,.12,.07,caps=(False,True))
for s in sides:
    box(.78*s,1.93,0,.3,1.34,1.55,gold,.055,caps=(False,False))
cab = [(.56,-.94),(.56,.98),(.68,1.205),(1.2,1.53),(2.96,.97),(3.17,.75),(3.17,-.99),(3.02,-1.13),(.75,-1.13)]
profile(0,-2.49,-.94,cab,gold,.095)
# Recessed-looking gaskets with inset tinted glass
def pane(poly):
    center = sum(map(V,poly),V((0,0)))/len(poly)
    profile(0,-2.55,-2.484,poly,dark,.022,(True,False))
    profile(0,-2.572,-2.548,[center+(V(p)-center)*.86 for p in poly],glass,.009,(True,False))
pane([(1.73,-.91),(1.73,-.34),(2.89,-.34),(2.89,-.91)])
pane([(1.76,-.16),(1.38,.41),(1.38,1.19),(2.88,.73),(2.88,-.16)])
profile(0,-2.575,-2.571,[(2.43,-.06),(2.76,.34),(2.76,.61),(2.18,-.06)],shine,caps=(True,False))
for width,y1,y2,offset,c in [(1.2,1.35,2.86,.013,dark),(1.05,1.44,2.77,.032,glass),(.94,.79,1.08,.02,dark),(.78,.84,1.03,.045,aqua)]:
    def front(y): return 1.53-(y-1.2)*.56/1.76 if y>=1.2 else 1.13+(y-.56)*.625
    a,b = front(y1)+offset,front(y2)+offset
    profile(0,-1.715-width/2,-1.715+width/2,[(y1,a-.04),(y1,a),(y2,b),(y2,b-.04)],c)
box(-1.715,2.1,-1.14,1.12,1.42,.05,dark,.08,axis=2)
box(-1.715,2.1,-1.17,.98,1.28,.03,glass,.06,axis=2)
# Counter-jib, ballast and forward truss
box(0,2.88,-3.25,1.46,.56,6.5,gold,.085,.06)
box(0,2.76,-5.39,1.85,2.29,1.82,gray,.15,.075)
for s in sides:
    box(s*.976,2.88,-5.34,.12,.55,2.2,gold,.055,.025,axis=0)
    x = s*.62
    box(x,2.81,8.25,.36,.42,16.5,gold,.06,.035,axis=2)
    profile(0,x-.18,x+.18,[(3,1),(4.17,2.05),(4.17,15.4),(3,16.5),(3,16.02),(3.8,15.21),(3.8,2.23),(3,1.5)],sun,.04)
    for i in range(10):
        bar((x,2.97 if i%2 else 3.84,2.18+i*1.308),(x,3.84 if i%2 else 2.97,2.18+(i+1)*1.308),.24,gold,cut=.035)
    for t in sides:
        bar((x,3,t*.83),(s*.405,6.61,t*.265),.39,gold,cut=.046)
    for i in range(3):
        def apex(j): return (s*(.62-.215*j/3),3.32+j*.92,(-1)**j*(.72-j*.145))
        bar(apex(i),apex(i+1),.21,gold,cut=.03)
    for z,y in [(-5.35,3.88),(13.3,4.1)]:
        bar((s*.35,6.57,0),(s*.55,y,z),.174,rope,n=8)
for z in (1.18,4,7,10,13,16.27):
    box(0,2.81,z,.92,.42,.36,gold,.04,axis=0,caps=(False,False))
for z in (2.23,6.6,11,15.23):
    box(0,3.985,z,.92,.37,.33,sun,.04,axis=0,caps=(False,False))
bar((-.59,6.58,0),(.59,6.58,0),.84,sun,n=16,caps=(True,True))
bar((-.74,6.58,0),(.74,6.58,0),.39,sea,n=12,caps=(True,True))
box(0,2.81,.5,.88,.42,1,gold,.04)
save('CraneTop',(3.925,7,23),3500)
box(0,-.3,0,1.34,.6,1.46,sea,.15,.055,axis=0)
for s in sides:
    for t in sides:
        bar((s*.664,-.25,.34*t),(s*.72,-.25,.34*t),.215,dark,n=10,caps=(False,True))
        bar((s*.719,-.25,.34*t),(s*.74,-.25,.34*t),.13,aqua,n=8,caps=(False,True))
    bar((s*.28,-.56,0),(s*.28,-.6,0),.22,iron,n=8,caps=(False,True))
save('CraneTrolley',(1.48,.6,1.46),400)

profile(0,-.34,.34,[(0,-.33),(0,.33),(-.41,.59),(-1.03,.31),(-1.03,-.31),(-.41,-.59)],gold,.062)
for s in sides:
    bar((.335*s,-.44,0),(.4*s,-.44,0),.4,iron,n=8,caps=(False,True))
    bar((.4*s,-.44,0),(.425*s,-.44,0),.295,gray,n=8,caps=(False,True))
# Hook centreline radius .35, tube radius .13, seat -1.38-.35+.13.
rows = []
def hookrow(y,z,theta,r=.13):
    rows.append([(r*cos(i*pi/4),y-r*sin(i*pi/4)*sin(theta),z+r*sin(i*pi/4)*cos(theta)) for i in range(8)])
hookrow(-.99,0,0)
hookrow(-1.09,.025,-.6)
hookrow(-1.16,.135,-1.15)
hookrow(-1.21,.258,-.92)
hookrow(-1.28,.33,-.44)
for i in range(11):
    a = pi*i/10
    hookrow(-1.38-.35*sin(a),.35*cos(a),a,.13 if i<10 else .095)
hookrow(-1.32,-.35,pi,.05)
sweep(rows,steel,(False,True))
save('CraneHook',(.85,1.86,1.18),400)

# Bundle, nine rods in staggered rows
for j in range(3):
    for i in range(3):
        z = (i-1)*.345 + (.084 if j==1 else -.084)
        y = .25+j*.3
        def rod(x,r):
            return [(x,y+r*cos(a*pi/4),z+r*sin(a*pi/4)) for a in range(8)]
        sweep([rod(x,r) for x,r in [(-1.7,.15),(-1.67,.172),(1.67,.172),(1.7,.15)]],'65828B')
        colors[-26] = colors[-1] = '8DAAB1'
for x in (-.86,.86):
    poly = [(0,-.41),(0,.32),(.29,.75),(.81,.75),(1.1,.32),(1.1,-.41),(.82,-.67),(.28,-.67)]
    # Wrap only the perimeter of the bundle
    poly.reverse()
    def band(t,k):
        return [(x+t,.55+(y-.55)*k,z*k) for y,z in poly]
    sweep([band(t,k) for t,k in [(-.17,.78),(-.16,1),(0,.965),(.16,1),(.17,.78)]],rope,(False,False))
save('LoadRebar',(3.4,1.10,1.42))
# Pallet and running bond. Only exposed faces, with sloping grout edges.
for i in (-1,0,1):
    box(i*.95,.14,0,.37,.28,2,wood,axis=2)
for i in range(4):
    box(0,.36,(i-1.5)*.5,2.3,.16,.475,'DB995C',axis=0)
def tile(axis,t,u,y,w,h,c,sign):
    def border(offset,delta):
        pts = [(u+a,y+b) if axis==2 else (y+b,u+a) for a,b in rect(w-delta,h-delta)]
        if (axis==0)==(sign>0): pts.reverse()
        return [(a,b,t+offset*sign) if axis==2 else (t+offset*sign,a,b) for a,b in pts]
    sweep([border(0,0),border(.045,.074)],c,(False,True))

reds = [brick,'ED965F','DB7348','EA8953']
for s in sides:
    for j in range(4):
        for axis,r,n in [(2,.91,4 if j%2 else 2),(0,1.04,2 if j%2 else 4)]:
            span = 2.08 if axis==2 else 1.82
            for i in range(n):
                tile(axis,s*r,span*((i+.5)/n-.5),.44+(j+.5)*.355,span/n,.355,reds[(i+2*j)%4],s)
for i in range(4):
    for j in range(2):
        x,z = (i-1.5)*.52,(j-.5)*.91
        sweep([[(x+b,1.86+k,z+a) for a,b in rect(.91-d,.52-d)] for k,d in [(0,0),(.04,.075)]],reds[(i+2*j+2)%4],(False,True))
save('LoadBricks',(2.3,1.9,2))

# Prefab panel, continuous opening through both skins
for s in sides:
    box(0,1.4+s*1.26,0,3,.28,.45,sea,.045,.025)
    for y,c in [(.85,sun),(1.99,cream)]:
        box(s*1.125,y,0,.75,1.14,.31,c,caps=(False,False))
box(0,.51,0,1.5,.46,.31,sun,caps=(False,False),skip=(0,2))
box(0,2.33,0,1.5,.46,.31,cream,caps=(False,False),skip=(0,2))
def frame(z,w,h,r):
    return [(x,1.42+y,z) for x,y in rect(w,h,r)]
for s in sides:
    rows = [frame(s*z,w,h,r) for z,w,h,r in [(.145,1.66,1.52,.116),(.2,1.66,1.52,.116),(.225,1.6,1.46,.105),(.225,1.22,1.08,.09),(.196,1.16,1.02,.075),(.02,1.16,1.02,.075)]]
    if s<0: rows = [a[::-1] for a in rows]
    sweep(rows,sea,(False,False))
    face(ring(rows[-1]),'92D6DE')
    for a,b in [(-.53,-.23),(.24,.37)]:
        # clip diagonal reflection to the rectangular pane
        pts = [(x,1.42+y,s*.022) for x,y in ([(-.546,-.08),(-.546,-.39),(.23,.48),(-.05,.48)] if a<0 else [(-.15,-.48),(.015,-.48),(.546,.13),(.546,.3)])]
        face(ring(pts if s>0 else pts[::-1]),shine)
save('LoadWall',(3,2.8,.45))

box(0,.22,0,1.3,.44,1.3,'78A3A2',.095,.055)
for i in range(4):
    if i%2:
        box(0,.72+i*.56,0,1.01,.56,1.01,cream,.068,.036)
    else:
        for s in sides:
            box(.251*s,.72+i*.56,0,.502,.56,1.01,('80AAA8' if i==2 else sand) if s>0 else cream,.054,.032)
box(0,2.84,0,1.15,.32,1.15,sea,.07,.032)
box(0,3.2,0,1.3,.4,1.3,'EB9257',.083,.045)
save('RoofPillar',(1.3,3.4,1.3))

box(0,.18,0,4,.36,.7,sea,.055,.034)
profile(2,-.29,.29,[(-1.92,.36),(1.92,.36),(1.92,1.22),(.93,1.22),(.59,.915),(-.59,.915),(-.85,1.35),(-1.38,1.62),(-1.38,2.5),(-1.92,2.5)],cream,.035)
for i in range(3):
    box((i-1)*.56,1.065,0,.56,.31,.46,reds[i],0,.024,axis=2)
for j,ends in enumerate([[-1.37,-.73,.03,.77,1.89],[-1.37,-1,-.19,.62],[-1.37,-.73,-.22],[-1.37,-.78]]):
    for i,(a,b) in enumerate(zip(ends,ends[1:])):
        box((a+b)/2,1.375+j*.31,0,b-a,.31,.46,reds[(i+j)%4],0,.032,axis=2)
for x in (.83,1.66):
    bar((x,1.52,0),(x,2.21,0),.18,'65878A',n=10,caps=(False,True))
bar((.86,1.89,0),(1.63,1.89,0),.117,iron,n=8)
for s in sides:
    for x,y,w in [(1.49,.815,.46),(1.14,.59,.43)]:
        box(x,y,.293*s,w,.17,.012,sand,.024,axis=2,caps=(s<0,s>0))
save('RoofWall',(4,2.5,.7))

# Reopen the actual files and compose an orthographic inspection sheet.
from mathutils import Quaternion
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
models = {}
for name,path in specs.items():
    bpy.ops.import_scene.gltf(filepath=str(path))
    ob, = [o for o in bpy.context.selected_objects if o.type=='MESH']
    models[name] = ob.data
    assert len(ob.data.materials)==1 and ob.data.color_attributes
    if name=='CraneHook':
        assert any((p.co-V((0,0,-1.6))).length<1e-5 for p in ob.data.vertices)
    if name=='CraneMast':
        assert all(abs(p.normal.z)<.999 for p in ob.data.polygons if all(
            abs(ob.data.vertices[i].co.z)<1e-5 or abs(ob.data.vertices[i].co.z-H)<1e-5 for i in p.vertices))
    bpy.data.objects.remove(ob,do_unlink=True)

def pose(name,x,y,yaw,pitch,scale=1,offset=(0,0,0)):
    ob = bpy.data.objects.new(name,models[name])
    scene.collection.objects.link(ob)
    rot = Quaternion((1,0,0),pitch) @ Quaternion((0,0,1),yaw)
    ob.rotation_mode = 'QUATERNION'
    ob.rotation_quaternion = rot
    ob.scale = (scale,)*3
    ob.location = V((x,0,y))+rot@V(xyz(offset))*scale

# Ropes belong to the preview only.
bpy.ops.mesh.primitive_cylinder_add(vertices=8,radius=.071,depth=3.6)
obj = bpy.context.object
m = bpy.data.materials.new('Preview')
m.use_nodes=True
m.node_tree.nodes.get('Principled BSDF').inputs[0].default_value=(.45,.226,.097,1)
obj.data.materials.append(m)
models['line'] = obj.data
bpy.data.objects.remove(obj,do_unlink=True)
for x,y,yaw,pitch in [(-25,0,.86,.37),(-4,-2,0,0),(11,-2,pi/2,0)]:
    def put(name,h,z=0,u=0): pose(name,x,y,yaw,pitch,1,(u,h,z))
    put('CraneBase',0)
    for i in range(5): put('CraneMast',1.7+i*H)
    top = 1.7+5*H
    put('CraneTop',top)
    put('CraneTrolley',top+2.6,13.3)
    put('CraneHook',top-1.6,13.3)
    for s in sides: put('line',top+.2,13.3,s*.28)

for name,x,scale,yaw in [('LoadRebar',-27,3.12,.91),('LoadBricks',-13,3.55,-.64),
        ('LoadWall',1,3.05,-.53),('RoofPillar',14,2.8,-.6),('RoofWall',26,2.91,-.52)]:
    pose(name,x,-14.13,yaw,.35,scale)

bpy.ops.object.camera_add(location=(0,-140,4.3),rotation=(pi/2,0,0))
scene.camera = bpy.context.object
scene.camera.data.type = 'ORTHO'
scene.camera.data.ortho_scale = 69
scene.camera.data.clip_end = 300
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
scene.cycles.samples=20
scene.cycles.use_denoising=True
scene.render.resolution_x=2070
scene.render.resolution_y=1260
scene.render.resolution_percentage=100
scene.view_settings.view_transform='Standard'
scene.render.film_transparent=True
scene.render.filepath=str(sheet)
bpy.ops.render.render(write_still=True)
img = bpy.data.images.load(str(sheet))
pix = np.array(img.pixels[:],dtype=np.float32).reshape((-1,4))
pix[:,:3] = pix[:,:3]*pix[:,3:]+1-pix[:,3:]
pix[:,3]=1
img.pixels.foreach_set(pix.ravel())
img.save()
print('DONE',sheet)
