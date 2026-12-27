"""시내버스. 참고 그림 art/gemini_raw/버스.png. Blender 5 배경 실행: blender -b -P tools/build_bus.py [-- render]
앞은 -X, 타고 내리는 문은 차의 오른쪽(블렌더 +Y). 게임 크기 그대로(1배)로 쓴다. 도구 함수는 build_guest_cars.py 것을 같이 쓴다"""
from pathlib import Path
LIBRARY=True
exec(compile(open(Path(__file__).with_name('build_guest_cars.py'),encoding='utf-8').read(),'lib','exec'))
S=dict(paint='63b893',roof='f6e8c8',step=.7)
bpy.ops.wm.read_factory_settings(use_empty=True); scene=bpy.context.scene; mats.clear(); parts={'Body':[]}
FX,RX,W,TOP,LOW,BELT=-6.6,6.6,2.12,5.55,.72,2.62; FW,RW,R=-3.55,3.85,.92; AR=R+.13
def rr(a,b,w,r,z):
    out=[]
    for cx,cy,t0 in ((b-r,w-r,0),(a+r,w-r,pi/2),(a+r,-w+r,pi),(b-r,-w+r,3*pi/2)):
        out+=[(cx+r*cos(t0+pi/2*i/8),cy+r*sin(t0+pi/2*i/8),z) for i in range(9)]
    return out
def nose(z): return FX+.10+.62*ss(BELT-.1,TOP-.2,z)*.8    # 앞유리가 살짝 눕는다
def back(z): return RX-.16*ss(BELT,TOP,z)
rows=[]
for z in [LOW,LOW+.05,LOW+.14,1.3,1.9,BELT-.25,BELT,2.95,3.4,3.9,4.35]+[TOP-1.0*(1-sin(pi/2*t/9)) for t in range(1,10)]:
    d=corner(TOP-z,1.0)*.95+corner(z-LOW+.03,.16); w=W-.07*ss(BELT,TOP,z)
    rows.append(rr(nose(z)+d*.85,back(z)-d*.85,w-d,max(.12,.72-d*.3),z))
rows.append([(p[0]*.6,p[1]*.6,TOP+.05) for p in rows[-1]])
body=obj(loft(rows),'body',PAINT); body.data.materials.append(mat(ROOF)); body.data.materials.append(mat(DARK))
for x in (FW,RW):
    for s in (-1,1):
        bpy.ops.mesh.primitive_cylinder_add(vertices=32,radius=AR,depth=1.5,location=(x,s*W,R),rotation=(pi/2,0,0)); c=bpy.context.object
        bpy.ops.object.transform_apply(location=True,rotation=True,scale=True); c.data.materials.append(mat(DARK))
        m=body.modifiers.new('b','BOOLEAN'); m.object=c; m.operation='DIFFERENCE'; m.solver='EXACT'
        bpy.context.view_layer.objects.active=body; bpy.ops.object.modifier_apply(modifier='b'); bpy.data.objects.remove(c)
bm=bmesh.new(); bm.from_mesh(body.data); bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=(0,0,BELT),plane_no=(0,0,1))
for f in bm.faces:
    n=body.data.materials[f.material_index].name if f.material_index<len(body.data.materials) else PAINT
    if n!=DARK: f.material_index=1 if f.calc_center_median().z>BELT else 0
bm.to_mesh(body.data); bm.free(); body.data.shade_smooth(); parts['Body'].append(body); bvh=tree([body])
def pane(side,a,b,z0,z1,to=.12,split=None):
    P=rounded([(a,z0),(b,z0),(b,z1),(a,z1)],.24,5); patch(side,P,BLACK,.02,step=.3); patch(side,rounded([(a+.09,z0+.09),(b-.09,z0+.09),(b-.09,z1-.09),(a+.09,z1-.09)],.18,5),GLASS,.045,step=.3)
    if split is not None: line(side,[(split,z0+.05),(split,z1-.05)],.045,BLACK,False,off=.05,step=.6)
Z0,Z1=2.92,4.42
# 앞
F=rounded([(-1.72,2.86),(1.72,2.86),(1.60,4.52),(-1.60,4.52)],.34,6); patch('-x',F,BLACK,.03,step=.16)
patch('-x',rounded([(-1.62,2.96),(1.62,2.96),(1.50,4.42),(-1.50,4.42)],.28,6),GLASS,.07,step=.16)
for y in (-1.0,.2): line('-x',[(y,3.0),(y+.85,3.24)],.025,TIRE,False,off=.10)
box((nose(TOP)+1.02,0,TOP+.02),(1.25,2.7,.86),ROOF,.2)      # 행선판 (글자 없음)
Bx=nose(TOP)+1.02-.625
for r,c,k in ((0,BLACK,0),(.07,SILVER,.03)):
    o=box((Bx-.02-k,0,TOP+.10),(.06,2.3-2*r,.50-2*r),c,.02)
for s in (-1,1):
    for rad,c,off in ((.37,SILVER,.05),(.29,LAMP,.10)): patch('-x',[(s*1.42+rad*cos(tau*i/22),1.92+rad*sin(tau*i/22)) for i in range(22)],c,off,step=.14)
    for d in (-.13,0,.13): line('-x',[(s*1.42+d,1.72),(s*1.42+d,2.12)],.014,CREAM,False,off=.12)
line('-x',[(-.75,2.0),(.75,2.0)],.035,DARK,False,off=.0); line('-x',[(-.75,1.82),(.75,1.82)],.035,DARK,False,off=.0)
# 범퍼는 앞뒤 모서리를 감싼다
def bumper(front):
    x0=(FX-.10 if front else RX+.12); e=-1 if front else 1; sec=[]
    path=[(x0-e*(1.55-.0),s) for s in ()]
    pts=[V((x0-e*1.15,-W-.05,0)),V((x0-e*.62,-W-.05,0))]+[V((x0-e*(.62-.62*sin(pi/2*i/6)),-W-.05+.62*(1-cos(pi/2*i/6)),0)) for i in range(1,7)]
    pts+= [V((p.x,-p.y,0)) for p in reversed(pts)]
    prof=[(-.10,.02),(.05,-.02),(.12,.08),(.12,.50),(.05,.60),(-.10,.58)]
    bm=bmesh.new(); rings=[]
    for i,p in enumerate(pts):
        a=pts[max(0,i-1)]; b=pts[min(len(pts)-1,i+1)]; t=(b-a).normalized(); n=V((t.y,-t.x,0)); n=n if n.dot(V((e,0,0)))+n.dot(V((0,p.y,0)))*.2>0 else -n
        rings.append([bm.verts.new((p.x+n.x*u,p.y+n.y*u,.62+v)) for u,v in prof])
    for a,b in zip(rings,rings[1:]):
        for j in range(len(prof)): bm.faces.new((a[j],a[(j+1)%len(prof)],b[(j+1)%len(prof)],b[j]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1]); bmesh.ops.recalc_face_normals(bm,faces=bm.faces); parts['Body'].append(obj(bm,'bumper',ROOF))
    box((x0+e*.13,0,.95),(.08,.95,.34),CREAM if front else ROOF,.04)
    for s in (-1,1): box((x0+e*.12,s*1.30,.94),(.06,.36,.16),AMBER if front else RED,.03)
bumper(True); bumper(False)
# 뒤
patch('+x',rounded([(-1.55,2.95),(1.55,2.95),(1.46,4.42),(-1.46,4.42)],.32,6),BLACK,.03,step=.2); patch('+x',rounded([(-1.45,3.05),(1.45,3.05),(1.36,4.32),(-1.36,4.32)],.26,6),GLASS,.06,step=.2)
line('+x',rounded([(-1.05,2.45),(1.05,2.45),(1.05,1.38),(-1.05,1.38)],.12),.022,DARK,off=-.005); line('+x',rounded([(-.5,2.02),(.5,2.02),(.5,1.72),(-.5,1.72)],.08),.018,DARK,off=-.005)
for s in (-1,1):
    patch('+x',rounded([(s*1.36,2.42),(s*1.76,2.42),(s*1.76,1.48),(s*1.36,1.48)],.12),SILVER,.03,step=.2)
    patch('+x',rounded([(s*1.42,2.36),(s*1.70,2.36),(s*1.70,1.86),(s*1.42,1.86)],.08),RED,.07,step=.2); patch('+x',rounded([(s*1.42,1.80),(s*1.70,1.80),(s*1.70,1.54),(s*1.42,1.54)],.07),AMBER,.07,step=.2)
# 오른쪽: 앞문, 창, 가운데 문, 창 둘
doors={}
def leaf(name,x0,x1,z0,z1,glass):
    """문짝 하나: 아래는 칠, 위는 크림, 유리. 게임이 옆으로 민다"""
    keep=parts['Body']; parts['Body']=[]
    patch('+y',[(x0,z0),(x1,z0),(x1,min(BELT,z1)),(x0,min(BELT,z1))],PAINT,.065,step=.18)
    patch('+y',[(x0,BELT),(x1,BELT),(x1,z1),(x0,z1)],ROOF,.065,step=.18)
    a,b=x0+.13,x1-.13
    patch('+y',rounded([(a,glass[0]),(b,glass[0]),(b,glass[1]),(a,glass[1])],.15),BLACK,.085,step=.18); patch('+y',rounded([(a+.06,glass[0]+.06),(b-.06,glass[0]+.06),(b-.06,glass[1]-.06),(a+.06,glass[1]-.06)],.11),GLASS,.105,step=.18)
    doors[name]=parts['Body']; parts['Body']=keep
def doorway(x0,x1,z0,z1):
    patch('+y',rounded([(x0-.05,z0-.04),(x1+.05,z0-.04),(x1+.05,z1+.05),(x0-.05,z1+.05)],.08),TIRE,.035,step=.18,deep=.05)
    box(((x0+x1)/2,W-.02,z0-.06),(x1-x0,.16,.10),SILVER,.03)
doorway(-5.72,-4.80,1.02,4.44); leaf('DoorFront',-5.70,-4.82,1.04,4.42,(1.24,4.24))
pane('+y',-4.36,-2.62,Z0,Z1)
doorway(-2.20,-.40,1.02,4.44); leaf('DoorMidL',-2.18,-1.31,1.04,4.42,(1.9,4.24)); leaf('DoorMidR',-1.29,-.42,1.04,4.42,(1.9,4.24))
pane('+y',.06,2.66,Z0,Z1,split=1.36); pane('+y',3.10,5.72,Z0,Z1,split=4.41)
# 왼쪽: 운전석 창과 큰 창 넷
for a,b,m in ((-5.72,-4.72,None),(-4.30,-1.86,-3.08),(-1.42,1.02,-.20),(1.46,3.60,None),(4.04,5.76,None)): pane('-y',a,b,Z0 if m or a>-5 else 2.7,Z1,split=m)
for side,s in (('-y',-1),('+y',1)):
    for x in (FW,RW):
        tube([V((x+(AR+.05)*cos(q),s*(W+.02),R+(AR+.05)*sin(q))) for q in [lerp(-.05,pi+.05,i/16) for i in range(17)]],.15,PAINT,False)
    # 거울
    m=V((nose(3.4)+.30,s*(W-.12),3.55)); tube([m,m+V((-.16,s*.46,.10))],.05,BLACK,False); box(m+V((-.18,s*.52,-.18)),(.20,.36,.72),BLACK,.10); box(m+V((-.07,s*.52,-.18)),(.06,.26,.58),GLASS,.03)
box((2.4,0,TOP+.10),(2.6,2.3,.34),ROOF,.14)
for i in range(4): box((1.6+.52*i,0,TOP+.275),(.12,1.7,.04),SILVER,.015)
bpy.context.view_layer.update()
for o in parts['Body']: o.data.transform(o.matrix_world); o.matrix_world=Matrix.Identity(4)
final=[join(parts['Body'],'Body',V((0,0,0)))]
for n,ps in doors.items():
    for o in ps: o.data.transform(o.matrix_world); o.matrix_world=Matrix.Identity(4)
    final.append(join(ps,n,V((0,0,0))))
def bus_wheel(name,x,y):
    s=-1 if y<0 else 1; got=[]
    def lathe(prof,c,n=24):
        bm=bmesh.new(); vs=[[bm.verts.new((r*cos(tau*i/n),yy*s,r*sin(tau*i/n))) for i in range(n)] for r,yy in prof]
        for a,b in zip(vs,vs[1:]):
            for i in range(n): bm.faces.new((a[i],a[(i+1)%n],b[(i+1)%n],b[i]))
        if prof[-1][0]>.001: bm.faces.new(vs[-1])
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces); got.append(obj(bm,'w',c))
    lathe([(.70,-.34),(.88,-.30),(R,-.18),(R,.18),(.88,.30),(.74,.34),(.58,.30)],TIRE,28)
    lathe([(.58,.28),(.56,.34),(.50,.34),(.44,.20),(.24,.20),(.20,.36),(.15,.40),(.0005,.41)],SILVER)
    for k in range(6):
        q=tau*k/6; bm=bmesh.new(); bmesh.ops.create_circle(bm,cap_ends=True,segments=8,radius=.06,matrix=Matrix.Translation((.34*cos(q),.215*s,.34*sin(q)))@Matrix.Rotation(-s*pi/2,4,'X')); got.append(obj(bm,'h',DARK))
    return join(got,name,V((x,y,R)),False)
for n,x,s in (('WheelFrontL',FW,-1),('WheelFrontR',FW,1),('WheelRearL',RW,-1),('WheelRearR',RW,1)): final.append(bus_wheel(n,x,s*(W-.30)))
merge(final); bpy.context.view_layer.update()
co=[o.matrix_world@V(c) for o in final for c in o.bound_box]
print('CAR bus tri',sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in final),'mats',[len(o.data.materials) for o in final],'size',[round(max(c[i] for c in co)-min(c[i] for c in co),2) for i in range(3)],'low',round(min(c.z for c in co),3))
bpy.ops.object.select_all(action='DESELECT')
for o in final: o.select_set(True)
(root/'shop3d/models/transit').mkdir(exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(root/'shop3d/models/transit/bus.glb'),export_format='GLB',use_selection=True,export_apply=True,export_vertex_color='NONE')
if 'render' in sys.argv:
    render_at=(('front',(-14,16,8)),('back',(19,17,11)),('left',(-14,-20,10)))
    scene.render.engine='CYCLES'; scene.cycles.samples=12; scene.cycles.use_denoising=True; scene.render.resolution_x,scene.render.resolution_y=640,460; scene.view_settings.view_transform='Standard'
    w=scene.world=bpy.data.worlds.new('w'); w.use_nodes=True; b=next(n for n in w.node_tree.nodes if n.type=='BACKGROUND').inputs; b[0].default_value=(.75,.82,.95,1); b[1].default_value=.75
    sun=bpy.data.objects.new('s',bpy.data.lights.new('s','SUN')); sun.data.energy=2.6; sun.data.angle=.1; sun.rotation_euler=(radians(-38),radians(-18),radians(20)); scene.collection.objects.link(sun)
    bpy.ops.mesh.primitive_plane_add(size=90); g=bpy.data.materials.new('g'); g.use_nodes=True; next(n for n in g.node_tree.nodes if n.type=='BSDF_PRINCIPLED').inputs[0].default_value=(.42,.44,.46,1); bpy.context.object.data.materials.append(g)
    cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); scene.collection.objects.link(cam); scene.camera=cam; cam.data.lens=62
    for name,at in render_at:
        cam.location=at; cam.rotation_euler=(V((0,0,2.7))-V(at)).to_track_quat('-Z','Y').to_euler(); scene.render.filepath=str(root/('.godot/bus_%s.png'%name)); bpy.ops.render.render(write_still=True)
