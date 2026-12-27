"""Blender -b --factory-startup -P tools/build_van_new.py"""
from pathlib import Path
from math import cos, sin, pi, sqrt, radians
import json, struct, sys
import bpy, bmesh
from mathutils import Vector as V, Matrix

root = Path(__file__).resolve().parents[1]
models = root/'shop3d/models'
out = root/'.godot/van'
out.mkdir(parents=True, exist_ok=True)
target = out/'car_van.glb'
scene = bpy.context.scene
def clear():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    for m in list(bpy.data.materials):
        bpy.data.materials.remove(m)
clear()
P,K,S,C,G,H,A,R = 'paint','292729','bbbcb8','fff1cf','344550','fffdee','ff912b','d8202c'
colors = [P,K,S,C,G,H,A,R]
materials = []
for c in colors:
    m = bpy.data.materials.new(c)
    materials.append(m)
    m.use_nodes = True
    p = m.node_tree.nodes['Principled BSDF'].inputs
    h = '62b8aa' if c==P else c
    col = [((int(h[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4)]+[1]
    p['Base Color'].default_value = m.diffuse_color = col
    p['Roughness'].default_value = {K:.72,G:.25,S:.32}.get(c,.43)
    if c in (H,R):
        p['Emission Color'].default_value = col
        p['Emission Strength'].default_value = .45

mesh = bmesh.new()
scratch = bpy.data.meshes.new('scratch')
def finish(name, origin=(0,0,0)):
    data = bpy.data.meshes.new(name)
    mesh.to_mesh(data)
    mesh.clear()
    for m in materials:
        data.materials.append(m)
    ob = bpy.data.objects.new(name,data)
    scene.collection.objects.link(ob)
    ob.location = origin
    return ob

def loft(rows,c,bevel=0,segments=2,band=None):
    bm = bmesh.new()
    rings = [[bm.verts.new(v) for v in row] for row in rows]
    def face(vs,mat):
        bm.faces.new(vs).material_index = colors.index(mat)
    face(rings[0],c)
    face(rings[-1],c)
    for j,(a,b) in enumerate(zip(rings,rings[1:])):
        for i in range(len(a)):
            face((a[i-1],a[i],b[i],b[i-1]),band(j,i) if band else c)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    bm.normal_update()
    if bevel:
        bmesh.ops.bevel(bm,geom=bm.edges[:]+bm.verts[:],material=colors.index(c),offset=bevel,segments=segments,profile=.5,affect='EDGES',clamp_overlap=True)
    assert all(e.is_manifold for e in bm.edges)
    if bm.calc_volume(signed=True)<0:
        bmesh.ops.reverse_faces(bm,faces=bm.faces[:])
    bm.normal_update()
    for f in bm.faces: f.smooth = True
    for e in bm.edges: e.smooth = e.calc_face_angle()<.85
    bm.to_mesh(scratch)
    bm.free()
    mesh.from_mesh(scratch)

def box(x,y,z,l,w,h,c,r=.035,n=2,bend=False):
    start=len(mesh.verts)
    loft([[(x+i*l/2,y+j*w/2,z+k*h/2) for i,j in ((1,1),(-1,1),(-1,-1),(1,-1))]
          for k in (-1,1)],c,min(r,.48*min(l,w,h)),n)

    if bend:
        for v in mesh.verts[:][start:]:
            v.co.x+=section(v.co.z)[1]-4.625

def lathe(center,axis,profile,c,n=20):
    d = V(axis).normalized()
    u = d.orthogonal().normalized()
    v = d.cross(u)
    loft([[V(center)+d*t+r*(cos(i*2*pi/n)*u+sin(i*2*pi/n)*v)
           for i in range(n)] for t,r in profile],c)

# Height, nose, tail, half width, corner radius
profile = [
 (.50,-4.21,4.05,1.65,.48),(.57,-4.39,4.16,1.81,.54),
 (.74,-4.51,4.36,1.89,.56),(1.04,-4.57,4.535,1.935,.58),
 (1.42,-4.58,4.63,1.96,.6),(1.73,-4.55,4.62,1.97,.60),
 (1.95,-4.47,4.56,1.96,.58),(2.04,-4.4,4.52,1.96,.57),
 (2.15,-4.23,4.47,1.95,.55),(2.24,-3.85,4.43,1.93,.52),
 (2.39,-3.71,4.37,1.91,.50),(2.95,-3.35,4.11,1.85,.47),
 (3.53,-2.92,3.80,1.76,.44),(3.77,-2.72,3.64,1.71,.44),
 (3.96,-2.48,3.39,1.61,.46),(4.06,-2.22,3.17,1.44,.49),
 (4.12,-1.85,2.76,1.08,.50),(4.15,-1.22,2.18,.61,.36)]
def section(z):
    for a,b in zip(profile,profile[1:]):
        if z<=b[0]:
            return [x+(y-x)*(z-a[0])/(b[0]-a[0]) for x,y in zip(a[1:],b[1:])]
    raise ValueError(z)

def contour(row):
    z,x0,x1,w,r = row
    result = []
    for x,s,k in ((x1,1,1),(x0,-1,1),(x0,-1,-1),(x1,1,-1)):
        for i in range(6):
            a = (i if s==k else 5-i)*pi/10
            result.append((x-s*r*(1-cos(a)),k*(w-r+r*sin(a)),z))
        if s!=k:
            result.extend((x,k*(w-r)*t,z) for t in (.5,0,-.5))
    return result
loft([contour(row) for row in profile],P,band=lambda j,i:C if 6<=j<=7 else P)
body = finish('shell')
axles = (-3.15,2.95)
for x in axles:
    for s in (-1,1):
        bpy.ops.mesh.primitive_cylinder_add(vertices=36,radius=.91,depth=1.4,
            location=(x,1.97*s,.8),rotation=(pi/2,0,0))
        cutter = bpy.context.object
        cutter.data.materials.append(materials[1])
        mod = body.modifiers.new('arch','BOOLEAN')
        mod.operation='DIFFERENCE'
        mod.solver='EXACT'
        mod.object=cutter
        mod.material_mode='TRANSFER'
        bpy.context.view_layer.objects.active=body
        bpy.ops.object.modifier_apply(modifier=mod.name)
        bpy.data.objects.remove(cutter,do_unlink=True)
mesh.from_mesh(body.data)
bpy.data.objects.remove(body,do_unlink=True)
mesh.normal_update()
for e in mesh.edges:
    assert e.is_manifold
    if e.calc_face_angle()>.85: e.smooth=False

# A row follows the local body section, including the quarter-round corners.
def point(side,s,u,z,d):
    a,b,w,r=section(z)
    q=max(0,a+r-u,u-b+r) if side else max(0,abs(u)-w+r)
    recess=r-sqrt(max(0,r*r-q*q))
    if side: return (u,s*(w+d-recess),z)
    return ((b if s>0 else a)+s*(d-recess),u,z)

def panel(side,s,low,high,z0,z1,r,c,depth=.045,trim=.0,base=-.04):
    rows=[]
    zs=[z0+r*(1-cos(i*pi/6)) for i in range(4)]
    zs += [p[0] for p in profile if z0+r+.025<p[0]<z1-r-.025]
    zs += [z1-r*(1-cos(i*pi/6)) for i in reversed(range(4))]
    if trim: zs.extend((z0+trim,z1-trim))
    zs=sorted(set(zs))
    for z in zs:
        t=(z-z0)/(z1-z0)
        cut=r-sqrt(max(0,r*r-max(0,r-min(z-z0,z1-z))**2))
        l,h=[a+(b-a)*t for a,b in zip(low,high)]
        l+=cut
        h-=cut
        margin=trim or (h-l)*.25
        us=[l,l+margin,(l+h)/2,h-margin,h]
        rows.append([point(side,s,u,z,depth) for u in us]+
                    [point(side,s,u,z,base) for u in reversed(us)])
    def shade(j,i):
        return G if trim and i in (2,3) and zs[j]>=z0+trim and zs[j+1]<=z1-trim else c
    loft(rows,c,band=shade)

for s in (-1,1):
    for axle in axles:
        rim=[]
        for i in range(19):
            angle=i*pi/18
            row=[]
            for radius,d in ((.917,-.06),(.917,.028),(.961,.049),(1.002,-.021)):
                row.append(point(True,s,axle+radius*cos(angle),.8+radius*sin(angle),d))
            rim.append(row)
        loft(rim,P)
    for low,high in [((-3.34,-.96),(-2.43,-.96)),((-.76,1.36),(-.76,1.36)),((1.56,4.0),(1.56,3.28))]:
        panel(True,s,low,high,2.35,3.77,.24,K,trim=.055)
    for x,z in [(-.86,.73),(1.46,.73),(-3.38,1.78)]:
        panel(True,s,(x-.007,x+.007),(x-.007,x+.007),z,2.35,.006,K,.009)
    box(-.36,s*1.891,.735,3.66,.024,.015,K,0)
    for x in (-1.21,-.49):
        box(x,s*1.974,1.82,.39,.09,.085,S)
    box(2.55,s*1.969,1.823,2.09,.05,.051,S,.02,1)
    box(-3.09,s*1.94,2.43,.15,.26,.095,K)
    box(-3.12,s*2.009,2.57,.259,.22,.46,P,.082,3)
    box(-2.991,s*2.009,2.57,.035,.177,.31,S,.017,1)
    panel(False,s,(-1.55,1.55),(-1.37,1.37),2.34,3.79,.245,K,.055,.065)
    box(s*4.515,0,.827,.55,3.75,.41,S,.19,3)
    box(s*4.79,0,.84,.07,1.01,.30,K)
    box(s*4.83,0,.84,.04,.925,.235,C,.018,1)
    lathe((-4.54,s*1.226,1.56),(-1,0,.065),[(-.21,.31),(.055,.326),(.115,.282)],S)
    lathe((-4.54,s*1.226,1.56),(-1,0,.065),[(.09,.245),(.16,.23),(.191,.152)],H)
    box(-4.575,s*1.23,1.147,.10,.36,.14,A,.048)
    box(4.564,s*1.472,1.554,.228,.39,.91,S,.11,3,True)
    box(4.658,s*1.472,1.485,.135,.298,.611,R,.067,3,True)
    box(4.654,s*1.472,1.881,.116,.281,.156,A,.053,2,True)
    panel(False,1,(s*1.19-.009,s*1.19+.009),(s*1.19-.009,s*1.19+.009),1.115,2.248,.008,K,.012)
    box(.46,s*1.035,4.345,3.35,.099,.119,S,.047)
    for x in (-.88,1.8):
        box(x,s*1.035,4.183,.18,.168,.29,K,.045)
box(-4.571,0,1.46,.166,1.56,.615,S,.08,3)
box(-4.65,0,1.46,.052,1.4,.469,K,.025)
for z in (1.384,1.536):
    box(-4.683,0,z,.048,1.371,.049,S,.018,1)
for s in (-1,1):
    seam=[(2.245,1.19),(2.28,1.25),(2.32,1.46),(2.37,1.55),
          (2.46,1.61),(2.95,1.55),(3.53,1.49),(3.68,1.46),(3.78,1.40),(3.85,1.30)]
    loft([[point(False,1,s*u+du,z,d) for du,d in
           ((-.012,-.04),(.012,-.04),(.012,.022),(-.012,.022))] for z,u in seam],K)
box(4.575,0,1.123,.032,2.39,.019,K,0)
box(4.633,0,1.672,.13,.67,.155,K,.062)
box(4.696,0,1.71,.079,.59,.09,S,.039)
box(3.50,0,3.898,.50,3.12,.126,P,.06,3)
for x in (-1.08,-.31,.46,1.23,2):
    box(x,0,4.292,.132,2.118,.095,S,.033,1)
finish('Body')
for s,letter in ((-1,'L'),(1,'R')):
    for x,label in zip(axles,('Front','Rear')):
        axis=(0,s,0)
        lathe((0,0,0),axis,[(-.28,.675),(-.25,.765),(-.16,.8),(.16,.8),(.25,.765),(.28,.675)],K,24)
        lathe((0,0,0),axis,[(.25,.412),(.295,.404),(.32,.356)],S)
        lathe((0,0,0),axis,[(.31,.309),(.33,.309)],K)
        lathe((0,0,0),axis,[(.323,.27),(.37,.256),(.4,.189)],S)
        finish('Wheel'+label+letter,(x,s*1.67,.8))
# Check winding separately for every connected shell before glTF splits normals.
for ob in scene.objects:
    bm=bmesh.new()
    bm.from_mesh(ob.data)
    assert all(e.is_manifold and e.is_contiguous for e in bm.edges)
    bmesh.ops.triangulate(bm,faces=bm.faces[:])
    todo=set(bm.faces)
    while todo:
        stack=[todo.pop()]
        volume=0
        origin=stack[0].verts[0].co.copy()
        while stack:
            f=stack.pop()
            a,b,c=[v.co-origin for v in f.verts]
            volume+=a.dot(b.cross(c))
            for edge in f.edges:
                for neighbour in edge.link_faces:
                    if neighbour in todo:
                        todo.remove(neighbour)
                        stack.append(neighbour)
        assert volume>0, (ob.name,origin,volume)
    bm.free()
    print('Closed',ob.name)
bpy.ops.export_scene.gltf(filepath=str(target),export_format='GLB',export_vertex_color='NONE')

def check(path):
    data=path.read_bytes()
    doc=json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
    bounds=[]
    centers={}
    tri=0
    for node in doc['nodes']:
        ofs=V(node.get('translation',[0]*3))
        centers[node['name']]=tuple(ofs)
        for p in doc['meshes'][node['mesh']]['primitives']:
            assert 'COLOR_0' not in p['attributes']
            tri+=doc['accessors'][p['indices']]['count']//3
            a=doc['accessors'][p['attributes']['POSITION']]
            bounds.extend(V(a[k])+ofs for k in ('min','max'))
    lo,hi=[V([op(v[i] for v in bounds) for i in range(3)]) for op in (min,max)]
    names=[m['name'] for m in doc['materials']]
    print('CHECK',path,tri,names,tuple(hi-lo),lo.y,flush=True)
    assert len(doc['scenes'][0]['nodes'])==len(doc['nodes'])==5
    if path==target: assert tri<=16000 and len(names)<=9 and {P,H,R}<=set(names) and abs(lo.y)<.0001
    return hi-lo,centers
size,centers=check(target)
original,old=check(models/target.name)
assert centers==old and all(abs(a/b-1)<.05 for a,b in zip(size,original))

draft='draft' in sys.argv
scene.render.engine='CYCLES'
scene.cycles.samples=3 if draft else 12
scene.cycles.use_denoising=True
scene.view_settings.exposure=-.55
scene.view_settings.view_transform='Standard'
scene.world.use_nodes=True
scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.68,.704,.74,1)
def view(name,angle,elev,group=False):
    clear()
    paths=[models/'street_taxi.glb',target,models/'street_schoolbus.glb',models/'car_sedan.glb'] if group else [target]
    for j,path in enumerate(paths):
        bpy.ops.import_scene.gltf(filepath=str(path))
        for o in bpy.context.selected_objects:
            o.matrix_world=Matrix.Translation(((j-(len(paths)-1)/2)*9.6,0,0)) @ Matrix.Rotation(radians(angle),4,'Z') @ o.matrix_world
    bpy.ops.object.light_add(type='SUN',rotation=(.56,-.53,-.1))
    bpy.context.object.data.energy=2.18
    bpy.context.object.data.angle=.32
    bpy.ops.mesh.primitive_plane_add(size=160)
    bpy.ops.object.camera_add(location=(0,-40*cos(elev),2.13+40*sin(elev)))
    cam=scene.camera=bpy.context.object
    cam.rotation_euler=(pi/2-elev,0,0)
    cam.data.type='ORTHO'
    cam.data.ortho_scale=38.4 if group else 11.2
    scene.render.resolution_x,scene.render.resolution_y=(1920,480) if group else (1120,820)
    scene.render.resolution_percentage=55 if draft else 100
    scene.render.filepath=str(out/(name+'.png'))
    bpy.ops.render.render(write_still=True)
view('side',0,0)
view('back',-43,.36)
view('front',43,.36)
view('together',43,.36,True)
