import bpy, bmesh, math, json, struct
from pathlib import Path
from mathutils import Vector as V, Matrix
from math import sin, cos, pi, atan2, hypot

root = Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
M, L, D, C, W, O, A, Y, G, K, T, S, F, R = (
    '5fb795','89d1ad','38816e','f3e3bf','fff2ce','f88641','cb562c',
    'ffca45','525457','303137','24252b','acb2af','999792','e84c31')
cx, cz = .25, .75
mx, mz = 7.05, -1.65
origins = {'카센터': (0,0,0), '리프트팔': (cx,cz,0), '회전판': (mx,mz,1.68)}
parts = {name: ([],[],[]) for name in origins}
part = '카센터'
palette = []

# Coordinates throughout are game X, Z, height.
def pos(x,z,h):
    return V((x,-z,h))

def add(vs, fs, color):
    verts, faces, colors = parts[part]
    start = len(verts)
    verts.extend(vs)
    if color not in palette:
        palette.append(color)
    for face in fs:
        faces.append(tuple(start+i for i in face))
        colors.append(palette.index(color))

def box(x,z,h,w,d,t,color,r=0,n=1,angle=0,cut=False,tilt=0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm,size=1)
    bmesh.ops.scale(bm,vec=(w,d,t),verts=list(bm.verts))
    if r:
        bmesh.ops.bevel(bm,geom=list(bm.edges),offset=min(r,.495*min(w,d,t)),
                        segments=n,profile=.5,affect='EDGES')
    bm.verts.index_update()
    bm.normal_update()
    rot = Matrix.Rotation(-angle,3,'Z') @ Matrix.Rotation(tilt,3,'Y')
    add([pos(x,z,h)+rot@v.co for v in bm.verts],
        [[v.index for v in f.verts] for f in bm.faces if not cut or f.normal.z>-.999],color)
    bm.free()

def lathe(center,axis,profile,color,n=12,base=True,cap=True):
    q = V((0,0,1)).rotation_difference(axis)
    vs = [center+q@V((r*cos(i*2*pi/n),r*sin(i*2*pi/n),h))
          for h,r in profile for i in range(n)]
    fs = []
    for j in range(len(profile)-1):
        for i in range(n):
            a,b = j*n+i,j*n+(i+1)%n
            fs.append((a,b,b+n,a+n))
    if base:
        fs.append(list(reversed(range(n))))
    if cap:
        fs.append(list(range(len(vs)-n,len(vs))))
    add(vs,fs,color)

def counter_layer(x,z,h,w,d,t,col,r,e):
    points = []
    for a,inset in [(-t/2,e),(-t/2+e,0),(t/2-e,0),(t/2,e)]:
        for j,(i,k) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]):
            for u in range(6):
                ang = (j+u/5)*pi/2
                points.append(pos(x+i*(w/2-r)+(r-inset)*cos(ang),
                                  z-k*(d/2-r)-(r-inset)*sin(ang),h+a))
    faces = []
    for j in range(3):
        for i in range(24):
            a,b = j*24+i,j*24+(i+1)%24
            faces.append((a,b,b+24,a+24))
    faces.append(list(range(72,96)))
    add(points,faces,col)

def rod(a,b,r,color,n=10,e=0,base=True,cap=True):
    a,b = pos(*a),pos(*b)
    h = (b-a).length
    profile = [(0,r-e),(e,r),(h-e,r),(h,r-e)] if e else [(0,r),(h,r)]
    lathe(a,(b-a).normalized(),profile,color,n,base,cap)

def disk(x,z,h,r,t,color,n=12,e=0,base=False):
    rod((x,z,h-t/2),(x,z,h+t/2),r,color,n,e,base)

def bar(x,z,u,v,h,width,thick,color,r=0):
    box((x+u)/2,(z+v)/2,h,hypot(u-x,v-z),width,thick,color,r,angle=atan2(v-z,u-x))

def wheels(x,z,w,d):
    for i in (-1,1):
        for j in (-1,1):
            a,b = x+w*i,z+d*j
            rod((a-.1,b,.135),(a+.1,b,.135),.135,K)
            rod((a,b,.135),(a+i*.11,b,.135),.06,S,8,base=False)
            box(a,b,.24,.12,.13,.18,G)

# Slab and paint
box(0,0,-.03,18,14,.06,F,.022,cut=True)
for x,z,w,d in [(0,-6.77,18,.46),(-8.77,.23,.46,13.54)]:
    box(x,z,.64,w,d,1.28,M,.075,2,cut=True)
    box(x,z,1.42,w,d,.36,C,.07,2,cut=True)
def stripe(x,z,w,d):
    box(x,z,.006,w,d,.012,Y,cut=True)
for s in (-1,1):
    stripe(cx+s*3.85,1.5,.19,11)
    stripe(cx+s*1.88,cz,.16,7.8)
    stripe(cx+s*1.425,cz+3.82,.75,.16)
stripe(cx,cz-3.82,3.6,.16)

# Lift columns with recessed inner guide channels
for s in (-1,1):
    x = cx+s*2.7
    box(x,cz,.075,1.17,1.66,.15,M,.05,cut=True)
    for j in (-1,1):
        for k in (-1,1):
            disk(x+j*.46,cz+k*.68,.17,.075,.06,S,6)
    box(x+s*.095,cz,2.28,.61,.94,4.36,M,.065,2,cut=True)
    box(x-s*.22,cz,2.28,.04,.56,4.33,K)
    for j in (-1,1):
        box(x-s*.3,cz+j*.365,2.28,.20,.21,4.34,L,.035)
    box(x,cz,4.45,.9,1.04,.30,C,.07,2)
    box(x+s*.1,cz,.315,.63,1,.33,D,.045)
    part = '리프트팔'
    # shoe stays within the channel through the full stroke
    box(x-s*.46,cz,.58,.43,.46,.84,O,.05)
    box(x-s*.61,cz,.36,.32,1.04,.25,A,.04)
    for j in (-1,1):
        a,b = x-s*.61,cz+j*.39
        u,v = cx+s*1.05,cz+j*1.69
        bar(a,b,u,v,.33,.27,.18,Y,.035)
        bar(a,b,a+.57*(u-a),b+.57*(v-b),.33,.35,.25,'ffb632',.04)
        disk(a,b,.35,.2,.34,Y,12,.025,True)
        disk(a,b,.54,.09,.06,S,6)
        disk(u,v,.35,.24,.17,Y,14,.025,True)
        disk(u,v,.475,.19,.11,K,14,.02)
    part = '카센터'
box(cx,cz,.045,4.6,.75,.09,M,.04,cut=True)
x = cx+2.7
box(x+.52,cz,2.49,.32,.73,.84,C,.07,2)
for h,c,r in [(2.65,R,.14),(2.33,M,.095)]:
    rod((x+.67,cz,h),(x+.77,cz,h),r,c,12,.02,False)
disk(x+.6,cz,1.45,.23,.87,G,14,.045,True)
disk(x+.6,cz,1.96,.085,.18,S)

# Reception and seats
x,z = -5.93,3.55
counter_layer(x,z,.12,1.72,4.85,.24,M,.42,.04)
counter_layer(x,z,.655,1.67,4.8,1.03,C,.4,.04)
counter_layer(x,z,1.135,1.83,4.98,.21,O,.47,.055)
counter_layer(x,z,1.213,1.66,4.8,.074,W,.39,.02)
box(-5.69,3.5,1.30,.54,.76,.1,G,.04)
box(-5.63,3.5,1.59,.15,.32,.62,G,.035)
box(-5.74,3.5,1.89,.15,1.39,.88,G,.07,2,tilt=.12)
box(-5.816,3.5,1.90,.02,1.21,.7,'29434b',tilt=.12)
box(-6.36,3.5,1.29,.41,1.12,.08,G,.03)
for j in range(3):
    box(-6.49+.13*j,3.5,1.336,.075,.99,.025,S)
box(x,5.27,1.39,.95,.92,.28,M,.085,2)
box(x,5.27,1.65,.83,.79,.31,C,.1,2)
box(x+.21,5.27,1.89,.24,.6,.24,C,.05)
box(x+.08,5.27,1.9,.04,.5,.14,K)
for i in range(3):
    for j in range(3):
        box(x-.32+i*.116,5.1+j*.17,1.81,.09,.13,.04,O if i==0 else G)
box(x,4.51,1.267,.47,.37,.03,'ffffff',angle=.26)
box(x,1.92,1.29,.79,.91,.08,S,.035)
box(x+.32,1.92,1.56,.09,.89,.59,C,.04,tilt=.25)
box(x+.27,1.92,1.57,.025,.78,.48,G,tilt=.25)
for z in (2.65,4.45):
    x = -4.39
    for i in (-1,1):
        for j in (-1,1):
            rod((x+.43*i,z+.49*j,.012),(x+.31*i,z+.39*j,.81),.067,G,8,base=False,cap=False)
        rod((x+.46,z+.39*i,.72),(x+.705,z+.39*i,1.69),.065,G,8)
    box(x,z,.77,1.14,1.33,.26,C,.125,3,cut=True)
    box(x+.47,z,1.40,.24,1.33,.85,C,.115,3,tilt=.15)
# Rolling tool chest and service cart along the left wall
x,z = -7.51,-3.78
wheels(x,z,.59,1.46)
box(x,z,1.11,1.62,3.53,1.65,M,.085,2,cut=True)
box(x,z,1.96,1.78,3.7,.2,C,.075,2,cut=True)
for a,w in [(z-.975,1.12),(z+.64,1.87)]:
    box(x+.81,a,1.13,.045,w,1.4,D)
    for j in range(3):
        h = .68+j*.45
        box(x+.85,a,h,.09,w-.065,.406,C,.04)
        box(x+.93,a,h+.12,.11,w-.14,.12,O,.03)
for a,b in [(-7.52,-4.52),(-7.56,-3.49)]:
    bar(a-.24,b+.38,a+.24,b-.38,2.118,.12,.1,S,.02)
    for s in (-1,1):
        u,v = a+.24*s,b-.38*s
        for j in (-1,1):
            bar(u-.08*j,v-.06*j,u+.19*s-.12*j,v-.22*s-.09*j,2.12,.093,.105,S,.02)
rod((-7.2,-2.5,2.16),(-7.2,-2.92,2.16),.115,O,10,.03)
rod((-7.2,-2.92,2.16),(-7.17,-3.38,2.16),.047,G,8)
x,z = -7.7,-.58
wheels(x,z,.4,.71)
for h in (.38,1.16):
    box(x,z,h,1.14,1.9,.22,O,.055,cut=True)
    box(x,z,h+.112,.95,1.72,.02,A)
for j in (-1,1):
    b = z+j*.89
    for i in (-1,1):
        rod((x+i*.48,b,.31),(x+i*.48,b,1.59),.07,M,8)
    rod((x-.54,b,1.58),(x+.54,b,1.58),.075,M,10)
for i in range(4):
    disk(x-.21,z-.57+i*.37,1.39,.14,.24,S,10)
    disk(x-.21,z-.57+i*.37,1.515,.084,.016,K,8)
rod((x+.2,z-.7,1.38),(x+.2,z+.04,1.38),.108,G)
rod((x+.2,z,1.38),(x+.2,z+.64,1.38),.12,C)
box(x,z,.68,.77,1.39,.38,M,.06)

# Three shelves, paired tires with recessed hubs
x,z = 1.04,-5.65
for i in (-1,1):
    for j in (-1,1):
        a,b = x+i*2.07,z+j*.73
        box(a,b,2.21,.17,.17,4.42,M,.035,cut=True)
        box(a,b,.105,.29,.29,.21,O,.025,cut=True)
for level in range(3):
    h = .33+level*1.43
    box(x,z,h,4.15,1.52,.16,C,.035)
    for s in (-1,1):
        for j in (-1,1):
            a = x+s*1.01+j*.36
            p = pos(a,z,h+.70)
            lathe(p,V((1,0,0)),[(-.255,.345),(-.33,.345),(-.33,.53),(-.25,.62),
                  (.25,.62),(.33,.53),(.33,.345),(.255,.345)],K,16,False,False)
            rod((a-.27,z,h+.7),(a+.27,z,h+.7),.355,G,16)
            if s==j or j==1:
                side = j
                rod((a+.26*side,z,h+.70),(a+.315*side,z,h+.70),.275,S,12,base=False)
                for k in range(5):
                    b,c = z+.176*cos(k*2*pi/5),h+.70+.176*sin(k*2*pi/5)
                    rod((a+.31*side,b,c),(a+.32*side,b,c),.064,K,6,base=False)
            for k in range(16):
                ang = (k+.5)*pi/8
                b,c = z+.607*cos(ang),h+.70+.607*sin(ang)
                rot = Matrix.Rotation(pi/2-ang,3,'X')
                pts = [pos(a,b,c)+rot@V((u,-.17*u+v,w)) for w in (-.025,.009)
                       for u,v in [(-.23,-.027),(.23,-.027),(.23,.027),(-.23,.027)]]
                add(pts,[(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],T)
# Oil drums
for i in range(2):
    for j in range(2):
        x,z = 4.54+1.49*i,-5.81+j*1.49
        col,edge = (M,D) if i==0 else (O,A)
        disk(x,z,.88,.654,1.74,col,20,.045)
        disk(x,z,.88,.66,.57,C,20)
        for h in (.08,.59,1.17,1.72):
            disk(x,z,h,.688,.087,col,20,.016)
        disk(x,z,1.765,.587,.015,L if i==0 else 'ffa15c',20)
        disk(x+.33,z-.15,1.803,.127,.06,S,10)
        disk(x+.33,z-.15,1.839,.074,.015,G,6)

# Tire changer
x,z = mx,mz
box(x,z-.48,.095,1.91,3.33,.19,M,.06,cut=True)
box(x,z-.41,.76,1.74,2.91,1.25,C,.115,2,cut=True)
box(x,z-.41,1.405,1.79,2.93,.17,M,.06)
box(x,z+.99,.74,1.45,.47,.25,O,.045,tilt=0)
for i in (-1,0,1):
    box(x+i*.46,z+1.19,.25,.2,.53,.15,G,.025)
    box(x+i*.46,z+1.39,.33,.29,.23,.1,S,.022)
box(x,z-1.46,1.66,.71,.68,.49,D,.055)
box(x,z-1.46,2.73,.54,.49,2.18,O,.07,2)
box(x,z-1.46,3.77,.69,.75,.45,O,.07,2)
box(x,z-.84,3.74,.28,2.26,.24,G,.04)
box(x,z+.14,3.73,.49,.46,.42,O,.045)
disk(x,z+.14,3.48,.098,1.56,G,10,base=True)
for i in range(6):
    disk(x,z+.14,4+i*.06,.134,.037,K,10,base=True)
box(x+.12,z+.14,2.72,.49,.21,.15,S,.035)
box(x+.91,z+.3,.78,.19,.58,1.14,G,.08,2)
rod((x+.9,z+.28,.72),(x+1.14,z+.28,.72),.38,S,12,.05)
bar(x+1.06,z+.22,x+1.37,z-1.29,.72,.28,.3,O,.045)
bar(x+.7,z-1.33,x+1.4,z-1.33,.72,.28,.3,O,.045)
rod((x+.89,z-.54,.93),(x+1.12,z-.54,1.63),.048,G)
disk(x+1.12,z-.54,1.63,.12,.18,K,10,.04,True)
disk(x,z,1.54,.44,.15,G,16)
part = '회전판'
disk(x,z,1.68,.758,.178,S,24,.04,True)
disk(x,z,1.78,.56,.039,G,16)
for i in range(4):
    a = pi/4+i*pi/2
    box(x+.54*cos(a),z+.54*sin(a),1.863,.54,.228,.18,G,.035,angle=a)
    box(x+.725*cos(a),z+.725*sin(a),1.976,.159,.23,.184,K,.024,angle=a)
part = '카센터'

def toolbox(x,z):
    box(x,z,.295,.91,1.52,.59,M,.073,2,cut=True)
    box(x,z,.675,.94,1.56,.28,O,.083,2,cut=True)
    for s in (-1,1):
        box(x+.47,z+.44*s,.545,.064,.165,.25,S,.02)
        box(x,z+.29*s,.88,.12,.1,.2,G,.025)
    box(x,z,.985,.12,.68,.111,G,.025)
toolbox(-4.71,-4.86)
toolbox(5.67,1.25)

# Hydraulic floor jack
x,z = 7.16,4.57
for s in (-1,1):
    a = x+s*.39
    box(a,z,.301,.136,1.84,.31,M,.05)
    for j in (-1,1):
        b = z+.82*j
        rod((a-.097,b,.172),(a+.097,b,.172),.172,K,12,.022)
        rod((a,b,.172),(a+.11*s,b,.172),.078,S,8)
rod((x-.49,z-.54,.43),(x+.49,z-.54,.43),.156,D)
rod((x,z-.66,.31),(x,z+.67,.34),.186,O,10)
box(x,z+.65,.41,.75,.23,.16,M,.035)
disk(x,z+.65,.54,.26,.153,G,14,.03,True)
rod((x,z-.55,.41),(x,z-.78,.96),.127,O)
rod((x,z-.72,.81),(x,z-1.41,2.53),.071,S)
rod((x,z-1.28,2.18),(x,z-1.51,2.75),.104,K,10,.022)
# Shared nearest-filtered palette
im = bpy.data.images.new('center_palette',len(palette)*4,4)
im.pixels = [v for c in palette for v in ([int(c[i:i+2],16)/255 for i in (0,2,4)]+[1])*4]*4
im.pack()
mat = bpy.data.materials.new('Center')
mat.use_nodes = True
nt = mat.node_tree
shader = next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED')
shader.inputs['Roughness'].default_value = .56
tex = nt.nodes.new('ShaderNodeTexImage')
tex.image = im
tex.interpolation = 'Closest'
nt.links.new(tex.outputs[0],shader.inputs['Base Color'])
for name,(verts,faces,colors) in parts.items():
    me = bpy.data.meshes.new(name)
    origin = pos(*origins[name])
    me.from_pydata([v-origin for v in verts],[],faces)
    me.update()
    me.materials.append(mat)
    uv = me.uv_layers.new()
    for f,c in zip(me.polygons,colors):
        for i in f.loop_indices:
            uv.data[i].uv = ((c+.5)/len(palette),.5)
        f.use_smooth = True
    me.set_sharp_from_angle(angle=math.radians(58))
    ob = bpy.data.objects.new(name,me)
    ob.location = origin
    scene.collection.objects.link(ob)
    mod = ob.modifiers.new('Normals','WEIGHTED_NORMAL')
    mod.keep_sharp = True
    print(name,len(me.loop_triangles),flush=True)

path = root/'shop3d/models/transit/car_center.glb'
bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_apply=True,export_vertex_color='NONE')
data = path.read_bytes()
g = json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
prims = [p for m in g['meshes'] for p in m['primitives']]
count = sum(g['accessors'][p['indices']]['count']//3 for p in prims)
print('RESULT',count,len(g['materials']),g['nodes'],flush=True)
assert len(g['materials'])==len(g['images'])==1
assert all('COLOR_0' not in p['attributes'] for p in prims)
assert count<=26000
scene.render.engine='CYCLES'
scene.cycles.samples=6
scene.cycles.use_denoising=True
scene.view_settings.view_transform='Standard'
scene.world=bpy.data.worlds.new('Sky')
scene.world.use_nodes=True
bg=next(n for n in scene.world.node_tree.nodes if n.type=='BACKGROUND')
bg.inputs[0].default_value=(.79,.84,.91,1)
bg.inputs[1].default_value=.76
sun=bpy.data.objects.new('Sun',bpy.data.lights.new('Sun','SUN'))
scene.collection.objects.link(sun)
sun.data.energy=2.35
sun.data.angle=.26
sun.rotation_euler=(.58,.42,0)
cam=bpy.data.objects.new('Camera',bpy.data.cameras.new('Camera'))
scene.collection.objects.link(cam)
scene.camera=cam
cam.data.type='ORTHO'
for view,at,scale,height,target in [('front',(23,-25,17),24.5,850,1.15),('top',(0,-2,35),20,1024,0)]:
    scene.render.resolution_x,scene.render.resolution_y=1280,height
    cam.data.ortho_scale=scale
    cam.location=at
    cam.rotation_euler=(V((0,0,target))-V(at)).to_track_quat('-Z','Y').to_euler()
    scene.render.filepath=str(root/('.godot/center_'+view+'.png'))
    bpy.ops.render.render(write_still=True)

