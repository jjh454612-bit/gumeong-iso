# Blender 5: blender -b --factory-startup -P tools/build_street_cars_a.py
import bpy, bmesh, math, json, struct
from math import pi, sin, cos, atan2
from mathutils import Vector as V, Matrix
from pathlib import Path

root=Path(__file__).resolve().parents[1]
models=root/'shop3d/models'
out=root/'.godot/street'
out.mkdir(exist_ok=True,parents=True)
scene=bpy.context.scene
K,G,S,H,R,A,C,D,W='292729','344550','bcb9b4','fffdee','d8202c','ff912b','fff3ce','986138','ce955d'
sides=(-1,1)
X,Y,Z=[V(v) for v in ((1,0,0),(0,1,0),(0,0,1))]
def material(c):
    if c in mats: return mats[c]
    m=mats[c]=bpy.data.materials.new(c)
    m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF').inputs
    col=[((int(c[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4)]+[1]
    p['Base Color'].default_value=m.diffuse_color=col
    p['Roughness'].default_value={G:.23,S:.32,K:.72}.get(c,.46)
    if c in (H,R):
        p['Emission Color'].default_value=col
        p['Emission Strength'].default_value=.45
    return m

def solid(points,faces,c,r=0,n=2,smooth=False):
    bm=bmesh.new()
    vs=[bm.verts.new(v) for v in points]
    for f in faces: bm.faces.new([vs[i] for i in f])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    if r:
        bm.normal_update()
        bmesh.ops.bevel(bm,geom=bm.edges[:]+bm.verts[:],offset=r,profile=.5,segments=n,affect='EDGES',clamp_overlap=True)
    assert all(e.is_manifold for e in bm.edges)
    if bm.calc_volume(signed=True)<0: bmesh.ops.reverse_faces(bm,faces=bm.faces[:])
    material(c)
    for f in bm.faces:
        f.material_index=list(mats).index(c)
        f.smooth=smooth or (r>0 and n>1)
    bm.normal_update()
    for e in bm.edges: e.smooth=e.calc_face_angle()<.87
    bm.to_mesh(tmp)
    bm.free()
    mesh.from_mesh(tmp)

def loft(rings,c,*args):
    m=len(rings[0])
    last=m*(len(rings)-1)
    faces=[list(range(m)),list(range(last,last+m))]
    for j in range(0,last,m):
        for i in range(m):
            a=j+i; b=j+(i+1)%m
            faces.append((a,b,b+m,a+m))
    solid(sum(rings,[]),faces,c,*args)

def panel(poly,y,w,c,r=0,n=2):
    loft([[(x,y+s*w/2,z) for x,z in poly] for s in sides],c,r,n)

def box(x,y,z,l,w,h,c,r=.025,n=1,angle=0):
    u=V((cos(angle),0,sin(angle)))
    v=V((-sin(angle),0,cos(angle)))
    loft([[V((x,y,z))+u*(a*l/2)+v*(b*h/2)+Y*(s*w/2)
           for a,b in [(-1,-1),(1,-1),(1,1),(-1,1)]] for s in sides],c,min(r,min(l,w,h)*.49),n)

def rod(a,b,r,c,r2=None,m=16,edge=0):
    a,b=V(a),V(b)
    d=(b-a).normalized()
    u=Z.copy() if abs(d.z)<.00001 else d.orthogonal().normalized(); v=d.cross(u)
    loft([[p+t*(u*cos(2*pi*i/m)+v*sin(2*pi*i/m)) for i in range(m)]
          for p,t in [(a,r),(b,r2 or r)]],c,edge,1,True)

def bar(p,q,y,w,h,c):
    a,b=p; x,z=q
    box((a+x)/2,y,(b+z)/2,math.hypot(x-a,z-b),w,h,c,.008,1,atan2(z-b,x-a))

def wheel(x,y,r):
    p=V((x,y,r))
    loft([[p+Y*y+(Z*cos(i*pi/12)+X*sin(i*pi/12))*t for i in range(24)] for y,t in [(-.235,r-.09),(-.207,r-.027),(-.14,r),(.14,r),(.207,r-.027),(.235,r-.09)]],K,0,1,True)
    for s in ([1,-1] if not y else [1 if y>0 else -1]):
        for a,b,t,c in [(.22,.26,.55,S),(.25,.274,.43,G),(.26,.297,.37,B if ice else S)]:
            rod(p+s*Y*a,p+s*Y*b,r*t,c,m=16,edge=.011)
    return p

def arch(x,z,r):
    return [(x-r*cos(i*pi/14),z+r*sin(i*pi/14)) for i in range(15)]

def fender(x,y,z,r,w):
    panel(arch(x,z,r)+arch(x,z,r+.12)[::-1],y,w,B,.028,1)

def glass(poly,y):
    mid=sum((V(p) for p in poly),V((0,0)))/len(poly)
    def rounded(scale):
        pts=[mid+(V(p)-mid)*scale for p in poly]
        result=[]
        for i,p in enumerate(pts):
            a=p+(pts[i-1]-p).normalized()*min(.12,(pts[i-1]-p).length*.42)
            b=p+(pts[(i+1)%len(pts)]-p).normalized()*min(.12,(pts[(i+1)%len(pts)]-p).length*.42)
            result.extend([a,.25*a+.5*p+.25*b,b])
        return result
    panel(rounded(1),y,.072,K,.012,1)
    panel(rounded(.92),y,.092,G,.009,1)

def screen(a,b,w,y=0):
    x,z=a; dx,dz=V(b)-V(a)
    angle=atan2(dz,dx)
    for t,c in [(0,K),(.021,G)]:
        center=V((x+dx/2,y,z+dz/2))
        u=V((cos(angle),0,sin(angle)))
        v=V((-sin(angle),0,cos(angle)))
        ring=[]
        for i,(a,b) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1))):
            for k in range(5):
                theta=(i+k/4)*pi/2
                ring.append(center+u*(a*(math.hypot(dx,dz)/2-2*t-.14)+.14*cos(theta))
                            +Y*(b*(w/2-2.5*t-.14)+.14*sin(theta)))
        loft([[p+v*(t+s*.045) for p in ring] for s in sides],c,.009,1)

def lights(x,y,z,r):
    for s in sides:
        p=V((x,s*y,z))
        rod(p+X*.08,p-X*.12,r,S,m=20,edge=.034)
        rod(p-X*.09,p-X*.17,r*.79,H,m=20,edge=.036)
        if not trike: box(x-.037,s*y,z-.44,.10,.34,.15,A,.044)
def grille(x,z,w,h):
    box(x,0,z,.18,w,h,S,.088,3)
    for i in (-1,0,1):
        box(x-.092,0,z+i*h*.26,.056,w-.17,h*.14,K,.025)
def mirror(x,z,y,c):
    for s in sides:
        rod((x,s*y,z-.25),(x-.12,s*1.88,z),.034,S,m=8)
        box(x-.12,s*1.86,z,.21,.31,.46 if c==S else .32,c,.09,3)
        box(x-.02,s*1.86,z,.04,.24,.32 if c==S else .22,G,.019)

def taxi():
    panel([(-3.58,.49),(-3.58,1.62),(-3.38,1.91),(-2.95,2.05),(-1.96,2.12),
           (2.69,2.12),(3.36,1.98),(3.58,1.72),(3.58,.49),(3.04,.49)]
          +arch(2.25,.68,.79)[::-1]+[(1.46,.49),(-1.46,.49)]+arch(-2.25,.68,.79)[::-1]+[(-3.04,.49)],0,3.46,B,.17,3)
    panel([(-2.14,1.88),(-1.23,3.42),(-.89,3.65),(-.47,3.72),(1.26,3.72),(1.68,3.59),
           (1.97,3.28),(2.63,1.93)],0,3.23,B,.21,4)
    screen((-1.969,2.17),(-1.24,3.40),2.74)
    screen((1.96,3.30),(2.53,2.14),2.68)
    for s in sides:
        glass([(-1.79,2.12),(-1.04,3.36),(-.76,3.48),(.1,3.48),(.1,2.12)],s*1.615)
        glass([(.26,2.12),(.26,3.48),(1.38,3.48),(1.71,3.25),(2.24,2.12)],s*1.615)
        for x in (-2.25,2.25): fender(x,s*1.67,.68,.77,.17)
        for x in (-.15,1.67): box(x,s*1.748,1.93,.41,.085,.102,S,.04)
        for i in range(11):
            box(-1.27+i*.25,s*1.736,1.59-.207*(i%2),.247,.024,.207,K,0)
        for a,b in [((-1.59,2),(-1.28,.68)),((.18,2),(.18,.68)),((1.95,2),(1.33,.68)),((-1.28,.68),(1.33,.68))]:
            bar(a,b,s*1.729,.012,.014,G)
        box(3.55,s*1.32,1.4,.17,.42,.64,R,.082)
        bar((-3.35,1.93),(-2.96,2.055),s*.91,.018,.016,W)
        bar((-2.96,2.055),(-2,2.123),s*.91,.018,.016,W)
    for x in (-3.54,3.54): box(x,0,.82,.42,3.61,.36,S,.16,3)
    grille(-3.63,1.32,1.91,.69)
    for s in sides: box(-3.75,s*.85,.86,.21,.18,.57,S,.08)
    lights(-3.58,1.29,1.56,.314)
    mirror(-1.48,2.24,1.61,B)
    box(.02,0,3.76,.61,1.39,.11,K,.05)
    panel([(-.24,3.8),(-.11,4.19),(.17,4.19),(.28,3.8)],0,1.21,C,.068,3)


def cargo():
    panel([(-3.03,.61),(-3.25,1.43),(-3.25,1.97),(-2.56,3.62),(-2.26,3.82),
           (-.79,3.82),(-.49,3.58),(-.49,.61)],0,3.08,B,.22,4)
    screen((-3.17,2.16),(-2.59,3.55),2.62)
    screen((-.49,3.43),(-.49,2.48),2.23)
    mirror(-2.67,2.46,1.52,S)
    lights(-3.25,1.08,1.77,.268)
    grille(-3.26,1.73,.43,.37)
    box(1.55,0,1.02,4.34,1.95,.48,K,.09)
    box(1.63,0,1.47,4.14,3.36,.19,B,.045)
    fender(-3.47,0,.69,.756,.82)
    for s in sides:
        glass([(-2.78,2.13),(-2.29,3.48),(-.83,3.48),(-.83,2.13)],s*1.54)
        box(-1.13,s*1.56,1.93,.43,.09,.103,S,.04)
        for x in (-2.79,-.78): box(x,s*1.54,1.45,.015,.013,1.34,G,0)
        box(-1.785,s*1.54,.81,2.02,.016,.016,G,0)
        for z in (1.21,1.91): box(-2.79,s*1.55,z,.19,.076,.116,B)
        box(-3.04,s*1.544,1.91,.24,.08,.122,A)
        rod((-3.47,s*.27,.69),(-2.94,s*.27,1.23),.083,S)
        fender(2.46,s*1.49,.69,.741,.57)
        box(1.62,s*1.6,1.95,4.13,.115,.86,B)
        for z in (1.58,2.36): box(1.62,s*1.61,z,4.21,.185,.12,B)
        for z in (1.81,2.1): box(1.62,s*1.659,z,4,.03,.044,B,.012,1)
        for x in (-.39,3.63): box(x,s*1.62,1.96,.139,.16,.89,B)
        box(3.64,s*1.32,1.22,.26,.52,.31,K)
        box(3.78,s*1.32,1.24,.059,.39,.19,R)
    for x in (-.39,3.63): box(x,0,1.95,.12,3.16,.86,B)
    for x,y,h in [(.43,-.74,1.55),(.43,.74,2.02),(2.48,-.74,1.54),(2.48,.74,1.08)]:
        z=1.55+h/2
        box(x,y,z,1.53,1.29,h,D,.018,1)
        for i in range(5):
            box(x,y+(i-2)*.251,z+h/2,1.52,.236,.062,W,0,1)
            box(x+.77,y+(i-2)*.251,z,.05,.233,h,W,0)
            box(x+(i-2)*.29,y+math.copysign(.65,y),z,.273,.05,h,W,0)
        for t in sides:
            for u in sides: box(x+t*.74,y+u*.63,z,.124,.123,h+.13,W,0,1)
            for u in sides:
                box(x,y+t*.64,z+u*h/2,1.56,.112,.127,W,0,1)
                box(x+t*.74,y,z+u*h/2,.121,1.27,.123,W,0,1)
        bar((x-.69,z-h*.47),(x+.69,z+h*.47),y+math.copysign(.69,y),.072,.118,W)

def cone():
    p=V((-.49,0,4.54))
    d=V((1,0,-.148)).normalized()
    v=d.cross(Y)
    box(.32,0,4.119,1.49,.46,.24,W)
    rod(p,p+d*2.47,.584,W,.066,16)
    rod(p-d*.04,p+d*.18,.63,W,m=16,edge=.05)
    for sign in sides:
        for j in range(8):
            prev=None
            for k in range(8):
                t=.18+.292*k
                a=j*pi/4+sign*t*1.44
                q=p+d*t+(.582-.21*t)*(Y*cos(a)+v*sin(a))
                if prev is not None: rod(prev,q,.016,W,m=4)
                prev=q
    bm=bmesh.new()
    bmesh.ops.create_icosphere(bm,subdivisions=2,radius=.61)
    bm.verts.index_update()
    pts=[]
    for vert in bm.verts:
        a=vert.co
        pts.append(p+d*(-.28+a.x*1.12-.21*max(0,-a.x/.61)**10)+Y*a.y+v*a.z)
    solid(pts,[[a.index for a in f.verts] for f in bm.faces],C)
    bm.free()

def truck():
    panel([(-3.79,.54),(-3.79,1.76),(-2.94,2.03),(3.79,2.03),(3.79,.54),(3.09,.54)]
          +arch(2.35,.64,.74)[::-1]+[(1.61,.54),(-1.61,.54)]+arch(-2.35,.64,.74)[::-1]+[(-3.09,.54)],0,3.39,B,.113,3)
    panel([(-2.95,2),(-2.39,3.83),(3.79,3.83),(3.79,2)],0,3.38,F,.096,3)
    box(.68,0,3.94,6.44,3.55,.303,B,.142,3)
    box(.68,0,3.86,6.52,3.615,.094,B,.041)
    for s in sides:
        screen((-2.9,2.16),(-2.454,3.62),1.426,s*.757)
        glass([(-2.77,2.24),(-2.38,3.42),(-2.21,3.42),(-2.21,2.24)],s*1.69)
        glass([(-2.11,2.24),(-2.11,3.59),(-1,3.59),(-1,2.24)],s*1.69)
        box(-1.32,s*1.701,2.071,.38,.096,.11,S)
        box(-.816,s*1.692,2.18,.016,.014,2.87,G,0)
        for x in (-2.35,2.35): fender(x,s*1.64,.64,.721,.189)
        box(3.783,s*1.421,1.252,.127,.32,.52,R,.06)
        box(-3.29,s*1.697,1.546,.328,.068,.127,A)
        box(1.46,s*1.7,2.788,3.357,.114,1.36,G,.05)
        box(1.46,s*1.8,2.147,3.54,.384,.132,F)
        for i in range(6):
            x=.035+i*.57; c=B if i%2==0 else F
            loft([[(x+a*.284,s*y,z+b*.038) for a,b in [(-1,-1),(1,-1),(1,1),(-1,1)]]
                  for y,z in [(1.68,3.611),(1.999,3.432)]],c)
            panel([(x-.283*cos(j*pi/8),3.438-.247*sin(j*pi/8)) for j in range(9)],s*1.98,.058,c)
        rod((-.19,s*1.71,2.9),(-.19,s*1.96,3.41),.028,S)
    for x in (-3.77,3.77): box(x,0,.692,.308,3.48,.328,F,.071)
    box(3.793,0,2.25,.018,.025,2.83,G,0)
    for s in sides: box(3.79,s*.76,2.916,.09,1.26,1.13,G,.043)
    mirror(-2.29,2.55,1.68,S)
    grille(-3.817,1.296,1.64,.755)
    lights(-3.8,1.227,1.387,.261)
    cone()


def finish(name,origin):
    global mesh
    data=bpy.data.meshes.new(name)
    for m in mats.values(): data.materials.append(m)
    mesh.transform(Matrix.Translation(-origin))
    bmesh.ops.triangulate(mesh,faces=mesh.faces[:])
    mesh.to_mesh(data)
    mesh.free()
    o=bpy.data.objects.new(name,data)
    scene.collection.objects.link(o)
    o.location=origin
    mesh=bmesh.new()

def clear():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete()
    for m in list(bpy.data.materials): bpy.data.materials.remove(m)

def verify(path):
    raw=path.read_bytes()
    j=json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
    acc=j['accessors']
    tri=0; bounds=[]
    for node in j['nodes']:
        offset=V(node.get('translation',[0]*3))
        for p in j['meshes'][node['mesh']]['primitives']:
            assert 'COLOR_0' not in p['attributes']
            tri+=acc[p['indices']]['count']//3
            a=acc[p['attributes']['POSITION']]
            bounds.extend([V(a[k])+offset for k in ('min','max')])
    lo,hi=[V([op(a[i] for a in bounds) for i in range(3)]) for op in (min,max)]
    names=[m['name'] for m in j['materials']]
    print('CHECK',path.stem,tri,names,tuple(hi-lo),lo.y,[n['name'] for n in j['nodes']],flush=True)
    assert tri<=16000 and len(names)<=9 and H in names and R in names and abs(lo.y)<.0001 and (hi-lo).z<4.062 and hi.y<=5.2

F='def4f2'
tmp=bpy.data.meshes.new('part')
cars=['street_trike','street_taxi','street_icecream']
for name,B,build,ax,radius,tread in zip(cars,['7aceb1','ffca37','81c9e7'],[cargo,taxi,truck],[2.46,2.25,2.35],[.69,.68,.64],[1.42,1.45,1.42]):
    clear()
    mats={}
    mesh=bmesh.new()
    ice=build==truck
    if ice: A=W
    trike=build==cargo
    build()
    finish('Body',V())
    if trike: finish('WheelFront',wheel(-3.47,0,radius))
    for s,label in zip(sides,'LR'):
        if not trike: finish('WheelFront'+label,wheel(-ax,tread*s,radius))
        finish('WheelRear'+label,wheel(ax,tread*s,radius))
    mesh.free()
    path=models/(name+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_apply=True,export_vertex_color='NONE')
    verify(path)

def preview(name,views,scale,width,height):
    clear()
    for car,x,y,deg in views:
        bpy.ops.import_scene.gltf(filepath=str(models/(car+'.glb')))
        for o in bpy.context.selected_objects:
            o.matrix_world=Matrix.Translation((x,y,0)) @ Matrix.Rotation(math.radians(deg),4,'Z') @ o.matrix_world
    scene.render.engine='CYCLES'
    scene.cycles.samples=7
    scene.view_settings.exposure=-.55
    scene.cycles.use_denoising=True
    scene.render.resolution_x=width; scene.render.resolution_y=height
    scene.render.resolution_percentage=100
    scene.view_settings.view_transform='Standard'
    scene.world=bpy.data.worlds.new('day')
    scene.world.use_nodes=True
    scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.68,.704,.74,1)
    bpy.ops.object.light_add(type='SUN',rotation=(.56,-.53,-.1))
    bpy.context.object.data.energy=2.18
    bpy.context.object.data.angle=.32
    bpy.ops.mesh.primitive_plane_add(size=160)
    bpy.ops.object.camera_add(location=(0,-40,2+40*math.tan(.358)))
    cam=scene.camera=bpy.context.object
    cam.rotation_euler=(pi/2-.358,0,0)
    cam.data.type='ORTHO'; cam.data.ortho_scale=scale
    scene.render.filepath=str(out/(name+'.png'))
    bpy.ops.render.render(write_still=True)

for car in cars:
    preview(car,[(car,-4.65,9.7,43),(car,4.65,9.7,0),(car,-4.65,-9.7,90),(car,4.65,-9.7,239)],18.6,1080,1060)
preview('together_a',[(car,(i-2)*8.9,0,43) for i,car in enumerate(['car_sedan',*cars,'car_van'])],45,1800,360)






