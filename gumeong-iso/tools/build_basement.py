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
ex = 6.7
origins = {'주차장': (0,0,0), '문왼쪽': (ex-.65,-13.38,0), '문오른쪽': (ex+.65,-13.38,0)}
parts = {name: ([],[],[]) for name in origins}
part = '주차장'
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

def rod(a,b,r,color,n=10,e=0,base=True,cap=True):
    a,b = pos(*a),pos(*b)
    h = (b-a).length
    profile = [(0,r-e),(e,r),(h-e,r),(h,r-e)] if e else [(0,r),(h,r)]
    lathe(a,(b-a).normalized(),profile,color,n,base,cap)


light='fff0bc'
white='fff9e6'
silver='c3cdcb'
def flat(x,z,w,d,c,h=.009):
    add([pos(x+i*w/2,z+j*d/2,h) for i,j in [(-1,1),(1,1),(1,-1),(-1,-1)]],[(0,1,2,3)],c)

# Concrete edge; split top into flush paving, walkway and service bay.
box(0,-2,-.4,54,24,.8,'cbbfae',.12,3,cut=True)
vs,fs,cs=parts[part]
for i,f in enumerate(fs):
    if all(abs(vs[j].z)<.00001 for j in f):
        del fs[i],cs[i]
        break
else:
    raise RuntimeError('slab top')
def paving(x,u,z,v,c):
    flat((x+u)/2,(z+v)/2,u-x,v-z,c,0)
paving(-26.88,26.88,9.68,9.88,'cbbfae')
paving(26.68,26.88,-13.88,9.68,'cbbfae')
paving(-26.88,26.68,.4,9.68,'939290')
paving(-8.6,26.68,-7.4,.4,'939290')
paving(-26.88,-26.6,-13.88,.4,'939290')
paving(-26.6,-8.6,-13.88,-13.6,'939290')
# Recess for the 0.06-thick workshop plate, including its four reveals.
flat(-17.6,-6.6,18,14,'939290',-.06)
corners=[(-26.6,.4),(-8.6,.4),(-8.6,-13.6),(-26.6,-13.6)]
for (x,z),(u,v) in zip(corners,corners[1:]+corners[:1]):
    add([pos(x,z,0),pos(u,v,0),pos(u,v,-.06),pos(x,z,-.06)],[(0,1,2,3)],'939290')
paving(-8.6,26.68,-13.88,-7.4,'d7cfc0')
for i in range(1,21):
    flat(-8.6+i*1.68,-10.64,.034,6.48,'bdb5aa',.004)
for i in range(4):
    flat(9.04,-7.42-i*1.62,35.28,.04,'bdb5aa',.005)
# Walls and rounded coping
for x,z,w,d in [(0,-13.8,54,.4),(-26.8,-1.8,.4,23.6)]:
    box(x,z,.90,w,d,1.40,M,.034,cut=True)
    box(x,z,3.265,w,d,3.39,C,.04,cut=True)
    box(x,z,5.04,w,d,.32,W,.115,3)
    box(x,z,.04,w,d,.32,D,.034)
box(0,-13.58,1.57,53.35,.085,.1,L,.03)
box(-26.58,-1.82,1.57,.085,23.34,.1,L,.03)
for x in (-23,-15.7,-6.5,1,11.5,19.4,23.6):
    box(x,-13.48,4.02,2.32,.32,.54,D,.13,2)
    box(x,-13.31,4.02,2.08,.32,.36,light,.12,2)
for z in (-8.7,3.6):
    box(-26.48,z,4.02,.32,2.32,.54,D,.13,2)
    box(-26.31,z,4.02,.32,2.08,.36,light,.12,2)
flat(-17.5,.5,18.2,.2,Y)
flat(-8.5,-6.6,.2,14,Y)
flat(-26.48,-6.6,.2,13.98,Y,.011)
flat(-17.55,-13.48,17.7,.2,Y,.012)
# Bay markers
flat(6.7,-6.91,27.46,.16,white)
for i in range(8):
    x=-6.95+i*3.9
    flat(x,-3.215,.16,7.23,white)
    if i==7: break
    u=x+1.95
    box(u,-6.22,.13,2.47,.4,.26,Y,.076,2,cut=True)
    for s in (-1,1):
        box(u+s*.79,-6.22,.136,.29,.417,.272,K,.07,cut=True)
for i in range(13):
    flat(-24+i*4,5.1,2.14,.17,Y)
for z,s in [(3,-1),(7.2,1)]:
    for x in (-18,0,17):
        flat(x-s*.86,z,3.88,.53,white)
        add([pos(x+s*u,z+s*v,.009) for u,v in [(1.08,1.22),(2.88,0),(1.08,-1.22)]],[(0,1,2)],white)
for i in range(6):
    flat(25.09+i*.33,5.2,.155,8.4,G)
for x in (-7,4.75,16.45):
    z=-7.2
    box(x,z,3.21,.8,.8,3.22,C,.082,2)
    box(x,z,1.44,.8,.8,.32,M,.045)
    for i in range(5):
        box(x,z,.13+i*.26,.8,.8,.26,[K,Y][i%2],.028,cut=i==0)
    box(x,z,5.01,.8,.8,.38,W,.072,2)
# Elevator
box(ex,-13.48,1.77,3.06,.29,3.54,G,.07,cut=True)
for s,name in [(-1,'문왼쪽'),(1,'문오른쪽')]:
    x=ex+s*1.52
    box(x,-13.32,1.75,.44,.6,3.5,M,.086,2,cut=True)
    box(x,-13.32,.19,.5,.64,.38,D,.055,cut=True)
    part=name
    box(*origins[name][:2],1.7,1.3,.18,3.4,silver,.035,2,cut=True)
    part='주차장'
box(ex,-13.32,3.59,3.53,.66,.38,M,.11,3)
box(ex,-13.39,4.2,1.56,.42,.73,D,.16,3)
box(ex,-13.17,4.2,1.32,.11,.55,'284649',.05)
for s in (-1,1):
    box(ex+.153*s,-13.096,4.22,.46,.065,.146,light,.026,tilt=.62*s)
box(ex+1.52,-13,1.64,.31,.13,.68,G,.056)
for h,c in [(1.77,light),(1.51,S)]:
    rod((ex+1.52,-13,h),(ex+1.52,-12.9,h),.093,c,10,base=False)
# Planters, broad lobed leaves
for x in (3.74,9.66):
    z=-12.36
    lathe(pos(x,z,0),V((0,0,1)),[(0,.45),(.08,.52),(.87,.65),(.91,.62)],O,16,False,False)
    lathe(pos(x,z,0),V((0,0,1)),[(.78,.65),(.83,.71),(.99,.71),(1.04,.64)],W,16,False)
    rod((x,z,1.03),(x,z,1.06),.58,'785143',14,base=False)
    for i in range(9):
        a=i*2.4
        r=.75 if i<6 else .36
        v=pos(r*cos(a),r*sin(a),.91 if i<6 else 1.44)
        lathe(pos(x,z,.91),v.normalized(),[(0,.08),(.54,.24),(.82,.26),(v.length-.13,.16),(v.length,.044)],
              ['469964','8bc864','31836a','71b754'][i%4],7,False)
# Nested carts: open rail baskets taper towards the nose
for i in range(5):
    x,z=-4.54+i*.83,-11.68
    for s in (-1,1):
        a=z+s*.59
        b=z+s*.405
        rod((x,a,.37),(x+1.87,b,.37),.069,S,6)
        rod((x-.27,a,1.98),(x,a,.37),.068,G,6)
        for u,v in [(x,a),(x+1.71,b)]:
            rod((u,v-.078,.18),(u,v+.078,.18),.18,K,8)
            box(u,v,.34,.12,.1,.19,S)
        for h in (.84,1.27,1.7):
            rod((x,a,h),(x+1.94,b,h),.048 if h!=1.7 else .071,M if h==1.7 else S,6)
        for j in range(1,6):
            u,v=x+1.94*j/5,a+(b-a)*j/5
            rod((u,v,.84),(u,v,1.7),.038,S,5,base=False,cap=False)
    rod((x-.27,z-.68,1.98),(x-.27,z+.68,1.98),.103,O,8)
    for h in (.37,.84,1.27,1.7):
        rod((x+1.94,z-.405,h),(x+1.94,z+.405,h),.05,M if h==1.7 else S,6)
    for j in range(4):
        rod((x+.43*j,z-.54+.04*j,.84),(x+.43*j,z+.54-.04*j,.84),.045,S,5)

# Two vending machines
for k,x in enumerate((14.35,17.02)):
    c=(O,M)[k]
    box(x,-12.54,.16,2.12,1.57,.32,G,.055,cut=True)
    box(x,-12.54,1.86,2.47,1.91,3.38,c,.174,3,cut=True)
    box(x,-11.565,2.381,2.16,.17,1.88,W,.082,2)
    box(x,-11.47,2.37,1.99,.047,1.63,'394c50')
    for j in range(3):
        h=1.91+j*.525
        box(x,-11.412,h-.222,1.99,.105,.075,W,.017)
        for i in range(5):
            u=x+(i-2)*.386
            box(u,-11.42,h,.268,.108,.336,[Y,R,L,'69bad3',O,W][(i+3*j+k)%6],.046)
            box(u,-11.42,h+.176,.17,.086,.047,S)
    box(x+.746,-11.545,1.05,.54,.16,.61,G,.055)
    box(x+.746,-11.45,1.15,.34,.05,.092,K)
    box(x+.746,-11.45,.94,.18,.05,.099,light)
    box(x-.37,-11.565,.83,1.36,.15,.56,A if not k else D,.07)
    box(x-.37,-11.48,.83,1.19,.081,.39,K,.04)
    box(x-.37,-11.409,.62,1.29,.23,.12,C,.043)
# Charging station and coiled lead
x,z=18.4,-7.63
box(x,z,.127,1.56,.86,.254,D,.081,2,cut=True)
box(x,z,1.49,1.24,.7,2.64,M,.155,3,cut=True)
box(x,z,2.22,1.275,.75,1.23,W,.139,3)
box(x,z+.373,2.22,.98,.128,.85,'26494b',.062,2)
for i in range(3):
    box(x+(i-1)*.224,z+.45,2.22,.148,.04,.39,L if i<2 else Y,.018)
box(x,z+.361,1.28,.55,.084,.12,D,.036)
def pipe(points,r,c,n=8):
    for a,b in zip(points,points[1:]):
        v=V(b)-V(a)
        e=v.normalized()*r*.35
        rod(V(a)-e,V(b)+e,r,c,n)
pipe([(x+u,z+.17,h) for u,h in [(.53,1.21),(.72,.53),(.93,.402),(1.17,.46),(1.32,.75),(1.32,1.64),(1.12,2.16),(.68,2.16)]],.073,K)
box(x+.82,z+.17,2.12,.5,.25,.28,G,.064)
box(x+.99,z+.17,1.943,.21,.25,.49,O,.046,tilt=-.36)
# Fire riser, branch, valve and portable extinguisher
for x,r,c,h in [(25.67,.165,R,4.89),(26.23,.107,S,4.89)]:
    rod((x,-13.24,0),(x,-13.24,h),r,c,12,base=False)
    for y in (.26,1.81,3.17,4.58):
        rod((x,-13.24,y-.09),(x,-13.24,y+.09),r+.055,G,10)
        box(x,-13.46,y,.25,.31,.14,G)
rod((25.67,-13.24,3.17),(22.28,-13.24,3.17),.126,R,10)
rod((22.28,-13.24,3.29),(22.28,-13.24,2.32),.132,R,10)
for u in (22.64,24.08,25.28):
    rod((u-.08,-13.24,3.17),(u+.08,-13.24,3.17),.169,A,10)
rod((25.67,-13.24,1.81),(25.67,-12.68,1.81),.112,S)
def ringpoint(a):
    return (25.67+.32*cos(a),-12.66,1.81+.32*sin(a))
pipe([ringpoint(i*pi/6) for i in range(13)],.059,O,6)
for i in range(3):
    rod((25.67,-12.66,1.81),ringpoint(i*2*pi/3),.039,O,6)
x,z=22.28,-12.72
box(x,z,.095,1.12,.98,.19,A,.065,cut=True)
lathe(pos(x,z,.18),V((0,0,1)),[(0,.31),(.08,.375),(1.28,.375),(1.43,.316),(1.55,.15)],R,16,False)
rod((x,z,.69),(x,z,1.09),.381,W,16)
rod((x,z,1.69),(x,z,1.98),.115,G)
box(x+.19,z,1.98,.72,.21,.132,K,.05)
box(x+.24,z,1.851,.53,.156,.093,O,.031,tilt=.16)
pipe([(x,z,1.82),(x-.39,z,1.83),(x-.55,z,1.58),(x-.55,z,.89)],.057,K)
rod((x-.55,z,1.04),(x-.55,z,.65),.103,G)
rod((x,z,1.79),(x,z+.21,1.79),.145,S)
rod((x,z+.21,1.79),(x,z+.23,1.79),.113,W)
# Shared nearest-filtered palette
im = bpy.data.images.new('basement_palette',len(palette)*4,4)
im.pixels = [v for c in palette for v in ([int(c[i:i+2],16)/255 for i in (0,2,4)]+[1])*4]*4
im.pack()
mat = bpy.data.materials.new('Basement')
mat.use_nodes = True
nt = mat.node_tree
shader = next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED')
shader.inputs['Roughness'].default_value = .56
tex = nt.nodes.new('ShaderNodeTexImage')
tex.image = im
tex.interpolation = 'Closest'
nt.links.new(tex.outputs[0],shader.inputs['Base Color'])
lamp = bpy.data.materials.new('lamp')
lamp.diffuse_color = (1,.86,.57,1)
for name,(verts,faces,colors) in parts.items():
    me = bpy.data.meshes.new(name)
    origin = pos(*origins[name])
    me.from_pydata([v-origin for v in verts],[],faces)
    me.update()
    me.materials.append(mat)
    if name=='주차장':
        me.materials.append(lamp)
    uv = me.uv_layers.new()
    for f,c in zip(me.polygons,colors):
        if palette[c]==light:
            f.material_index=1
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

path = root/'shop3d/models/transit/basement.glb'
bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_apply=True,export_vertex_color='NONE')
data = path.read_bytes()
g = json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
prims = [p for m in g['meshes'] for p in m['primitives']]
count = sum(g['accessors'][p['indices']]['count']//3 for p in prims)
print('RESULT',count,len(g['materials']),g['nodes'],flush=True)
assert {m['name'] for m in g['materials']}=={'Basement','lamp'} and len(g['images'])==1
assert all('COLOR_0' not in p['attributes'] for p in prims)
assert count<=22000
assert {n['name'] for n in g['nodes']}==set(origins)

for node in g['nodes']:
    mesh=g['meshes'][node['mesh']]
    acc=[g['accessors'][p['attributes']['POSITION']] for p in mesh['primitives']]
    bounds=[tuple(round(fn(a[key][j] for a in acc),4) for j in range(3))
            for key,fn in [('min',min),('max',max)]]
    print('Bounds',node['name'],bounds)
    if node['name']=='주차장':
        assert bounds==[(-27,-.8,-14),(27,5.2,10)]
    else:
        assert bounds==[(-.65,0,-.09),(.65,3.4,.09)]
# Stage only after export. Reopen the GLB so previews also test the export.
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
def place(file,x,z,h=0,scale=1,angle=0):
    before=set(scene.objects)
    bpy.ops.import_scene.gltf(filepath=str(file))
    transform=Matrix.Translation(pos(x,z,h)) @ Matrix.Rotation(angle,4,'Z') @ Matrix.Scale(scale,4)
    for ob in set(scene.objects)-before:
        if not ob.parent:
            ob.matrix_world=transform @ ob.matrix_world
place(path,0,0)
place(path.parent/'car_center.glb',-17.6,-6.6)
for x in (-1.1,10.6):
    place(path.parent.parent/'car_sedan.glb',x,-3.12,0,.70,pi/2)

scene.render.engine='CYCLES'
scene.cycles.samples=5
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
scene.render.resolution_percentage=100
for view,direction,scale,height,h in [('front',(17,-55,43),62,980,1.55),('top',(0,0,60),56,820,0)]:
    scene.render.resolution_x,scene.render.resolution_y=1800,height
    cam.data.ortho_scale=scale
    cam.location=V(direction)+pos(0,-2,h)
    cam.rotation_euler=(0,0,0) if view=='top' else (-V(direction)).to_track_quat('-Z','Y').to_euler()
    scene.render.filepath=str(root/('.godot/basement_'+view+'.png'))
    bpy.ops.render.render(write_still=True)
