"""고급 SUV 한 대 (샴페인·검정 투톤). Blender 5 배경 실행: blender -b -P tools/build_lux_suv.py [-- render]
앞은 -X, 고도의 +Z 는 블렌더의 -Y. 노드 이름과 문 경첩은 luxury_sedan.glb 와 같다."""
import bpy, bmesh, sys
from math import *
from mathutils import Vector as V, Matrix
from mathutils.bvhtree import BVHTree
from pathlib import Path
root=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
GOLD,BLACK,TRIM,SILVER,GLASS,TIRE,LAMP,RED,CREAM,DARK='d9c6a3','1b1b22','dcb060','bfc6d1','1c2836','1b1b20','fffdee','d8202c','f1e3cb','2b211f'
SHINE={GOLD:(.16,.18),BLACK:(.16,.1),TRIM:(.24,.25),SILVER:(.25,.15),GLASS:(.08,.1),TIRE:(.75,0),LAMP:(.2,0),RED:(.2,0),CREAM:(.6,0),DARK:(.8,0)}
mats={}
def mat(c):
    if c not in mats:
        m=mats[c]=bpy.data.materials.new(c); m.use_nodes=True
        p=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED').inputs
        col=[((int(c[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4)]+[1]
        p['Base Color'].default_value=m.diffuse_color=col
        p['Roughness'].default_value,p['Metallic'].default_value=SHINE[c]
        if c in (LAMP,RED):
            p['Emission Color'].default_value=col; p['Emission Strength'].default_value=.55
    return mats[c]
def obj(bm,name,c=None,smooth=True):
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o=bpy.data.objects.new(name,me); scene.collection.objects.link(o)
    if c: me.materials.append(mat(c))
    if smooth: me.shade_smooth()
    return o
def lerp(a,b,t): return a+(b-a)*t
def ss(a,b,x):
    t=max(0,min(1,(x-a)/(b-a))); return t*t*(3-2*t)
def corner(d,r): return r-sqrt(max(0,r*r-(r-d)**2)) if d<r else 0
def ring(n,e): 
    out=[]
    for i in range(n):
        a=tau*(i+.5)/n; c,s=cos(a),sin(a)
        out.append((copysign(abs(c)**(2/e),c),copysign(abs(s)**(2/e),s)))
    return out
def loft(rows):
    bm=bmesh.new(); vs=[[bm.verts.new(p) for p in r] for r in rows]; n=len(rows[0])
    for a,b in zip(vs,vs[1:]):
        for i in range(n): bm.faces.new((a[i],a[(i+1)%n],b[(i+1)%n],b[i]))
    bm.faces.new(vs[0][::-1]); bm.faces.new(vs[-1])
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    return bm

# ---------- 차체 ----------
L=4.1; FW,RW,WR,AR=-2.74,2.76,.84,.94
KK=WR/.89
# 바퀴 위 몸집: 문 아래쪽만 위로 늘린다
TALL=.27
def up(z): return z+TALL*max(0,min(1,(z-.74)/1.06))
def un(z): return z if z<.74 else z-TALL if z>1.80+TALL else .74+(z-.74)*1.06/(1.06+TALL)
def top(x): return 2.10+.10*ss(-4.0,-2.2,x)+.05*exp(-((x-RW)/.9)**2)-.07*ss(3.0,4.1,x)
def bump(x,c,w): return exp(-(abs(x-c)/w)**3.2)
def half(x): return 1.70+.20*bump(x,FW,1.12)+.24*bump(x,RW,1.2)
xs=[]
for t in range(9): xs.append(-L+.75*(1-cos(pi/2*t/8)))
xs+= [lerp(-L+.75,L-.7,i/26) for i in range(1,26)]
for t in range(9): xs.append(L-.7*(1-cos(pi/2*(8-t)/8)))
rows=[]
for x in xs:
    f=x+L; r=L-x
    dw=corner(f,.46)*.62+corner(r,.52)*.6
    dz=corner(f,.26)+corner(r,.20)
    lo=.46+.16*ss(-3.2,-4.1,x)*0+.14*(1-ss(-4.1,-3.2,x))+.14*ss(3.2,4.1,x)
    hi=top(x); zc,hz=(hi+lo)/2,(hi-lo)/2-dz*.75
    rows.append([(x,(half(x)-dw)*a*(1-.045*exp(-((zc+hz*b-1.15)/.32)**2)),zc+hz*b+(.035*(1-abs(a))**.5 if b>.9 and x<-1 else 0)) for a,b in ring(64,6.4)])
lower=obj(loft(rows),'lower')
def cut(target,make):
    make(); c=bpy.context.object; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    for v in c.data.vertices: v.co.z=un(v.co.z)
    c.data.materials.append(mat(DARK))
    m=target.modifiers.new('b','BOOLEAN'); m.object=c; m.operation='DIFFERENCE'; m.solver='EXACT'
    bpy.context.view_layer.objects.active=target; bpy.ops.object.modifier_apply(modifier='b')
    bpy.data.objects.remove(c)
lower.data.materials.append(mat(BLACK)); lower.data.materials.append(mat(GOLD)); lower.data.materials.append(mat(DARK))
for x in (FW,RW):
    for s in (-1,1):
        cut(lower,lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=40,radius=AR,depth=1.2,location=(x,s*1.68,WR),rotation=(pi/2,0,0)))
# 유리집
B0,B1=2.02,3.24
rows=[]
zs=[B0,2.15,2.3,2.48,2.66,2.84]+[B1-.34*(1-sin(pi/2*t/7)) for t in range(1,8)]
for z in zs:
    t=(z-B0)/(B1-B0)
    d=corner(B1-z,.34)
    xf=lerp(-1.50,.02,t**1.05)+d*.9; xr=lerp(3.98,3.02,t**1.05)-d*.8; w=lerp(1.67,1.43,t**1.15)-d*.55
    rows.append([((xf+xr)/2+(xr-xf)/2*a,w*b,z) for a,b in ring(64,5.2)])
m=[((xf+xr)/2+(p[0]-(xf+xr)/2)*.55,p[1]*.55,B1+.035) for p in rows[-1]]
rows.append(m)
# 지붕은 뒤로 갈수록 완만하게 내려간다
rows=[[(x,y,z-.17*ss(.6,3.5,x)*max(0,min(1,(z-B0-.3)/.7))) for x,y,z in r] for r in rows]
cabin=obj(loft(rows),'cabin',GOLD)

def tree(objs):
    v,f=[],[]
    for o in objs:
        n=len(v); v+=[tuple(p.co) for p in o.data.vertices]; f+=[[i+n for i in q.vertices] for q in o.data.polygons]
    return BVHTree.FromPolygons(v,f)
bvh=tree([lower,cabin])
AX={'-x':(V((-9,0,0)),V((1,0,0)),1,2),'+x':(V((9,0,0)),V((-1,0,0)),1,2),'-y':(V((0,-9,0)),V((0,1,0)),0,2),'+y':(V((0,9,0)),V((0,-1,0)),0,2),'+z':(V((0,0,9)),V((0,0,-1)),0,1)}
def drop(side,u,v,off):
    o,d,a,b=AX[side]; p=o.copy(); p[a]=u; p[b]=v
    h=bvh.ray_cast(p,d)
    if h[0] is None:
        q=bvh.find_nearest(V([p[i] if i in (a,b) else 0 for i in range(3)])); return q[0]-d*off
    return h[0]-d*off
def rounded(pts,r,n=6):
    out=[]; k=len(pts)
    for i in range(k):
        p,a,b=V(pts[i]),V(pts[i-1]),V(pts[(i+1)%k])
        u,w=(a-p),(b-p); q=min(r,u.length*.48,w.length*.48)
        s,e=p+u.normalized()*q,p+w.normalized()*q
        for t in range(n+1):
            t/=n; out.append(s*(1-t)**2+p*2*t*(1-t)+e*t*t)
    return out
def dense(pts,step,closed=True):
    out=[]; k=len(pts)
    for i in range(k if closed else k-1):
        a,b=V(pts[i]),V(pts[(i+1)%k]); n=max(1,ceil((b-a).length/step))
        out+=[a.lerp(b,j/n) for j in range(n)]
    if not closed: out.append(V(pts[-1]))
    return out
parts={'Body':[],'Door':[],'RearDoor':[]}
def patch(side,poly,c,off=.02,step=.17,to='Body',deep=.06):
    bm=bmesh.new(); pts=dense(poly,step)
    f=bm.faces.new([bm.verts.new((p[0],p[1],0)) for p in pts])
    for ax in (0,1):
        lo,hi=min(p[ax] for p in pts),max(p[ax] for p in pts); n=int((hi-lo)/step)
        for i in range(1,n+1):
            co=V((0,0,0)); co[ax]=lo+(hi-lo)*i/(n+1); no=V((0,0,0)); no[ax]=1
            bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=co,plane_no=no)
    d=AX[side][1]
    for v in bm.verts: v.co=drop(side,v.co.x,v.co.y,off)
    bm.normal_update()
    if sum((f.normal*f.calc_area() for f in bm.faces),V()).dot(d)>0: bmesh.ops.reverse_faces(bm,faces=bm.faces)
    e=[e for e in bm.edges if e.is_boundary]
    g=bmesh.ops.extrude_edge_only(bm,edges=e)['geom']
    for v in g:
        if isinstance(v,bmesh.types.BMVert): v.co+=d*deep
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    o=obj(bm,'patch',c); parts[to].append(o); return o
def tube(pts,r,c,closed=True,to='Body',res=2):
    cu=bpy.data.curves.new('t','CURVE'); cu.dimensions='3D'; cu.bevel_depth=r; cu.bevel_resolution=1 if r<.045 else res; cu.use_fill_caps=True
    s=cu.splines.new('POLY'); s.points.add(len(pts)-1); s.use_cyclic_u=closed
    for p,q in zip(s.points,pts): p.co=(*q,1)
    o=bpy.data.objects.new('t',cu); scene.collection.objects.link(o)
    me=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
    o=bpy.data.objects.new('t',me); scene.collection.objects.link(o); me.materials.clear(); me.materials.append(mat(c)); me.shade_smooth()
    parts[to].append(o); return o
def line(side,poly,r,c,closed=True,to='Body',off=.01,step=.14,res=2):
    return tube([drop(side,p[0],p[1],off) for p in dense(poly,step,closed)],r,c,closed,to,res)
def ball(at,size,c,to='Body',seg=16,rot=(0,0,0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=seg//2,location=at,rotation=rot); o=bpy.context.object
    o.scale=size; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True); o.data.materials.append(mat(c)); o.data.shade_smooth(); parts[to].append(o); return o
def box(at,size,c,r=.06,to='Body'):
    bpy.ops.mesh.primitive_cube_add(size=1,location=at); o=bpy.context.object; o.scale=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); o.data.materials.append(mat(c))
    m=o.modifiers.new('b','BEVEL'); m.width=r; m.segments=3; bpy.ops.object.modifier_apply(modifier='b'); o.data.shade_smooth_by_angle(angle=radians(50)) if hasattr(o.data,'shade_smooth_by_angle') else o.data.shade_smooth(); parts[to].append(o); return o

# ---------- 투톤 나누기와 문 떼기 ----------
SPLIT=1.80
DOORS={'Door':(-1,-1.42,.47),'RearDoor':(1,.47,1.80)}
LOW,HIGH=.74,3.065
PIL=V((-.89,0,2.28)); PILN=V((.62,0,-.83)).normalized()
def split(o):
    bm=bmesh.new(); bm.from_mesh(o.data)
    allg=lambda: bm.verts[:]+bm.edges[:]+bm.faces[:]
    if o is lower:
        cutg=bmesh.ops.bisect_plane(bm,geom=allg(),plane_co=(0,0,SPLIT),plane_no=(0,0,1))['geom_cut']
        for f in bm.faces:
            if f.material_index!=2: f.material_index=1 if f.calc_center_median().z>SPLIT else 0
    for x in (-1.42,.47,1.80): bmesh.ops.bisect_plane(bm,geom=allg(),plane_co=(x,0,0),plane_no=(1,0,0))
    for z in (LOW,HIGH): bmesh.ops.bisect_plane(bm,geom=allg(),plane_co=(0,0,z),plane_no=(0,0,1))
    for y in (-1.54,1.54): bmesh.ops.bisect_plane(bm,geom=allg(),plane_co=(0,y,0),plane_no=(0,1,0))
    if o is lower: bmesh.ops.bisect_plane(bm,geom=allg(),plane_co=(-.75,0,0),plane_no=(1,0,0))
    if o is cabin:   # 앞문은 A필러 뒤에서 자른다 (기둥은 차체에 남는다)
        bmesh.ops.bisect_plane(bm,geom=allg(),plane_co=PIL,plane_no=PILN)
    bm.normal_update()
    for name,(s,a,b) in DOORS.items():
        def inside(f):
            c=f.calc_center_median()
            if o is cabin and a<0 and (c-PIL).dot(PILN)<0: return False
            if o is lower and a<c.x<b and c.z>1.95 and c.y*s>1.54: return True   # 창 밑 턱은 문과 함께 열린다
            return a<c.x<b and LOW<c.z<HIGH and c.y*s>.9 and f.normal.y*s>(.55 if o is lower else .25) and f.material_index!=2 
        fs=[f for f in bm.faces if inside(f)]
        nb=bmesh.new(); vm={}
        for f in fs:
            g=nb.faces.new([vm.setdefault(v,None) or vm.__setitem__(v,nb.verts.new(v.co)) or vm[v] for v in f.verts]); g.material_index=f.material_index
        nb.normal_update()
        bmesh.ops.solidify(nb,geom=nb.faces[:],thickness=.07)
        d=obj(nb,name)
        for m in o.data.materials: d.data.materials.append(m)
        parts[name].append(d)
        bmesh.ops.delete(bm,geom=fs,context='FACES')
    # 안에서 보이는 막힌 판 없애기
    gone=[f for f in bm.faces if (o is cabin and f.normal.z<-.9) or (o is lower and -.75<f.calc_center_median().x<1.80 and abs(f.calc_center_median().y)<1.54 and f.calc_center_median().z>1.95)]
    bmesh.ops.delete(bm,geom=gone,context="FACES")
    bm.to_mesh(o.data); bm.free(); o.data.shade_smooth(); parts['Body'].append(o)
split(lower); split(cabin)

# ---------- 창문 ----------
for side in ('-y','+y'):
    d1='Door' if side=='-y' else 'Body'; d2='RearDoor' if side=='+y' else 'Body'
    for band,glass,to in (
        ([(-.80,2.28),(.19,3.02),(.4705,3.025),(.4705,2.28)],[(-.60,2.33),(.22,2.965),(.41,2.97),(.41,2.33)],d1),
        ([(.4695,2.28),(.4695,3.025),(1.8005,2.985),(1.8005,2.28)],[(.53,2.33),(.53,2.97),(1.74,2.93),(1.74,2.33)],d2),
        ([(1.7995,2.28),(1.7995,2.985),(2.45,2.90),(2.94,2.72),(2.32,2.31)],[(1.86,2.34),(1.86,2.925),(2.44,2.845),(2.79,2.70),(2.29,2.37)],'Body')):
        patch(side,rounded(band,.03,2),BLACK,.012,to=to); patch(side,rounded(glass,.09,3),GLASS,.026,to=to)
        line(side,[band[0],band[-1]],.026,SILVER,False,to=to,off=.025)
        if band[0][0]<-.5: line(side,[band[0],band[1],band[2]],.026,SILVER,False,to=to,off=.025)
        elif band[0][0]<1: line(side,[band[1],band[2]],.026,SILVER,False,to=to,off=.025)
        else: line(side,band[1:],.026,SILVER,False,to=to,off=.025)
WS=rounded([(-1.3,2.24),(1.3,2.24),(1.22,3.15),(-1.22,3.15)],.13)   # 지붕 바로 밑까지
patch('-x',WS,GLASS,.02,step=.08); line('-x',WS,.028,BLACK,step=.06)
RS=rounded([(-1.28,2.26),(1.28,2.26),(1.14,2.80),(-1.14,2.80)],.14)
patch('+x',RS,GLASS,.02); line('+x',RS,.028,BLACK)
SR=rounded([(0.22,-1.01),(2.24,-0.97),(2.24,0.97),(0.22,1.01)],.2)
patch('+z',SR,GLASS,.012,step=.3); line('+z',SR,.02,BLACK)
for s in (-1,1): tube([V((x,s*1.2,drop('+z',x,s*1.2,0).z+h)) for x,h in ((.18,-.02),(.38,.05),(.9,.065),(1.5,.065),(2.1,.05),(2.4,-.02))],.036,SILVER,False)

# ---------- 앞 ----------
def hug(o,k):   # 옆으로 휘는 곳에서도 차 겉면 위로 고르게 뜨게 한다
    for v in o.data.vertices:
        q=bvh.find_nearest(v.co); n=q[1] if q[1].x<.2 else -q[1]
        v.co+=n*k
    o.data.update()
G=rounded([(-1.0,1.88),(1.0,1.88),(1.06,1.42),(.74,.80),(-.74,.80),(-1.06,1.42)],.2,6)
patch('-x',G,TIRE,.02)
for k in range(-4,5):
    line('-x',[(k*.150,.88),(k*.222,1.42),(k*.210,1.81)],.044,SILVER,False,off=.05)
line('-x',G,.026,SILVER,off=.03,res=3)
line('-x',rounded([(-.90,1.81),(.90,1.81),(.95,1.42),(.66,.89),(-.66,.89),(-.95,1.42)],.16,4),.012,LAMP,off=.07)
for s in (-1,1):
    H=rounded([(s*1.20,1.88),(s*1.80,1.88),(s*1.76,1.62),(s*1.22,1.56)],.07)
    hug(patch('-x',H,TIRE,.03,step=.05),.03); hug(line('-x',H,.022,SILVER,off=.035,step=.05),.03)
    for a,b in ((1.27,1.43),(1.47,1.61)):
        patch('-x',rounded([(s*a,1.79),(s*b,1.80),(s*b,1.65),(s*a,1.63)],.04,3),LAMP,.09)
    line('-x',[(s*1.24,1.50),(s*1.70,1.55)],.026,LAMP,False,off=.03)
    A=rounded([(s*1.20,1.34),(s*1.66,1.42),(s*1.60,.86),(s*1.02,.80)],.09)
    hug(patch('-x',A,TIRE,.015,step=.05),.03); hug(line('-x',A,.02,SILVER,off=.02,step=.05),.03)
    for z in (1.02,1.18): line('-x',[(s*1.20,z),(s*1.56,z+.05)],.024,SILVER,False,off=.075)
tube([drop('-x',y,.64,.05) for y in [-1.5+3.0*i/24 for i in range(25)]],.07,SILVER,False)
patch('-x',rounded([(-.32,.60),(.32,.60),(.32,.74),(-.32,.74)],.03),CREAM,.13)
# ---------- 뒤 ----------
T=rounded([(-1.72,1.92),(1.72,1.92),(1.70,1.70),(1.2,1.74),(-1.2,1.74),(-1.70,1.70)],.06)
patch('+x',T,TIRE,.02)
patch('+x',rounded([(-1.66,1.87),(1.66,1.87),(1.64,1.77),(-1.64,1.77)],.03),RED,.05)
line('+x',T,.02,SILVER,off=.03)
for s in (-1,1):
    line('+x',[(s*1.60,1.68),(s*1.66,1.30)],.045,RED,False,off=.02)
    patch('+x',rounded([(s*.70,.60),(s*1.25,.60),(s*1.22,.80),(s*.74,.80)],.07),TIRE,.03); line('+x',rounded([(s*.70,.60),(s*1.25,.60),(s*1.22,.80),(s*.74,.80)],.07),.035,SILVER,off=.05)
patch('+x',rounded([(-.36,1.26),(.36,1.26),(.36,1.44),(-.36,1.44)],.05),CREAM,.03)
line('+x',[(-1.2,1.02),(1.2,1.02)],.03,SILVER,False,off=.02)
# 지붕 끝 날개와 안테나
W=[]
for x,z,h,w in ((2.45,3.02,.06,1.04),(2.75,3.035,.065,1.13),(3.05,3.03,.06,1.18),(3.30,3.02,.05,1.20),(3.46,3.015,.034,1.19),(3.52,3.013,.012,1.15)):
    W.append([(x-.16*abs(a)**3*ss(2.7,3.5,x),w*a,z+h*b-.05*abs(a)**3) for a,b in ring(48,3.4)])
parts['Body'].append(obj(loft(W),'wing',GOLD))
line('+x',[(-.34,2.90),(.34,2.90)],.02,RED,False,off=.03)
ball((2.56,0,drop('+z',2.56,0,0).z+.02),(.17,.04,.10),BLACK,seg=12)
# ---------- 옆 ----------
for side,s in (('-y',-1),('+y',1)):
    for x in (FW,RW):
        tube([V((x+AR*cos(a),drop(side,x+AR*1.03*cos(a),un(WR+AR*1.03*sin(a)),0).y,un(WR+AR*sin(a)))) for a in [lerp(-.22,pi+.22,i/26) for i in range(27)]],.03,SILVER,False)
    front,rear=('Door','Body') if s<0 else ('Body','RearDoor')
    for a,b,to in ((-1.38,.43,front),(.51,1.76,rear)):
        line(side,[(a,SPLIT-.0),(b,SPLIT)],.02,SILVER,False,to=to)
    line(side,[(-1.62,.92),(1.70,.92)],.03,TRIM,False) if False else None
    for x in (-1.42,.47): line(side,[(x,LOW),(x,2.0)],.012,TIRE,False,off=.0,res=1)
    line(side,[(1.80,1.42),(1.80,2.0)],.012,TIRE,False,off=0,res=1)
    line(side,[(-1.42,LOW),(1.62,LOW)],.012,TIRE,False,off=0,res=1)
    for x,w,to in ((.345,.11,front),(.80,.22,rear)):
        p=drop(side,x,1.98,.03); box(p,(w,.06,.06),SILVER,.03,to)
    # 앞 펜더 숨구멍, 아래 은색 선, 발판 밑 불빛
    patch(side,rounded([(-1.70,1.70),(-1.50,1.70),(-1.50,1.22),(-1.62,1.22)],.04),SILVER,.03)
    for q in (1.34,1.46,1.58): line(side,[(-1.64,q),(-1.53,q)],.018,TIRE,False,off=.05)
    for a,b,to in ((-1.36,.42,front),(.52,1.70,rear)): line(side,[(a,.98),(b,.98)],.02,SILVER,False,to=to)
    # 발판
    box((.02,s*1.70,.52),(3.3,.30,.13),BLACK,.05); box((.02,s*1.85,.53),(3.2,.05,.07),SILVER,.02)
    # 거울
    m=drop(side,-.86,2.26,0); 
    box(m+V((-.02,s*.25,.10)),(.24,.36,.27),GOLD,.1,front); box(m+V((.085,s*.25,.10)),(.09,.27,.19),GLASS,.03,front)
    tube([m+V((0,-s*.05,-.04)),m+V((0,s*.24,.03))],.05,BLACK,False,front)
line('+z',[(-3.85,0),(-1.62,0)],.02,SILVER,False,off=.0)
for s in (-1,1): line('+z',[(-3.8,s*.92),(-2.6,s*.98),(-1.45,s*1.12)],.028,GOLD,False,off=-.002,res=2)

# ---------- 안쪽 (문을 열면 보임) ----------
def room(src,k):
    bm=bmesh.new(); bm.from_mesh(src); bmesh.ops.reverse_faces(bm,faces=bm.faces)
    return bm
bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1)
for v in bm.verts:
    t=v.co.z>0; v.co=V((lerp(-1.46,1.72,v.co.x+.5) if not t else lerp(.25,1.8,v.co.x+.5),v.co.y*(3.1 if not t else 1.9),2.80 if t else .66))
bm.normal_update(); bmesh.ops.delete(bm,geom=[f for f in bm.faces if abs(f.normal.y)>.7],context="FACES_ONLY"); bmesh.ops.reverse_faces(bm,faces=bm.faces); parts["Body"].append(obj(bm,"room",DARK,False))
for x in (-.42,1.05):
    for s in (-1,1):
        box((x,s*.68,1.12),(.85,1.0,.34),CREAM,.12); box((x+.42,s*.68,1.72),(.28,1.0,1.1),CREAM,.12); box((x+.45,s*.68,2.42),(.2,.5,.28),CREAM,.08)
box((-1.15,0,1.5),(.35,2.7,.4),DARK,.1)

# ---------- 바퀴 ----------
def wheel(name,x,y):
    s=-1 if y<0 else 1; got=[]
    def lathe(prof,c,n=36):
        bm=bmesh.new(); vs=[[bm.verts.new((KK*r*cos(tau*i/n),yy*s,KK*r*sin(tau*i/n))) for i in range(n)] for r,yy in prof]
        for a,b in zip(vs,vs[1:]):
            for i in range(n): bm.faces.new((a[i],a[(i+1)%n],b[(i+1)%n],b[i]))
        if prof[-1][0]>.001: bm.faces.new(vs[-1])
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces); o=obj(bm,'w',c); got.append(o)
    lathe([(.6,-.29),(.80,-.29),(.865,-.22),(.89,-.1),(.89,.12),(.865,.22),(.82,.28),(.735,.295),(.70,.24)],TIRE,44)
    lathe([(.745,.26),(.74,.30),(.715,.31),(.695,.29),(.655,.20)],SILVER,44)
    lathe([(.66,.20),(.62,.06),(.12,.05)],TIRE,32)
    lathe([(.46,.07),(.46,.10),(.2,.10)],TRIM,24)
    for k in range(14):
        a=tau*(k//2)/7+(.13 if k%2 else -.13); bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1)
        for v in bm.verts:
            o=v.co.x>0; r=.69 if o else .10; w=(.115 if o else .075)*v.co.y; h=(.275 if o else .30) if v.co.z>0 else .15
            v.co=V((KK*(r*cos(a)-w*sin(a)),h*s,KK*(r*sin(a)+w*cos(a))))
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bmesh.ops.bevel(bm,geom=bm.edges[:],offset=.018,segments=1,affect='EDGES')
        got.append(obj(bm,'sp',SILVER))
    lathe([(.17,.12),(.17,.31),(.135,.345),(.0005,.36)],TRIM,20)
    return join(got,name,V((x,y,WR)),False)
def join(objs,name,origin,shift=True):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]; 
    if len(objs)>1: bpy.ops.object.join()
    o=bpy.context.object; o.name=name; o.data.name=name
    if shift: o.data.transform(Matrix.Translation(-origin))
    o.location=origin
    # 재질 칸 합치기
    slots=[m for m in o.data.materials]; uniq=[]
    for m in slots:
        if m not in uniq: uniq.append(m)
    idx=[uniq.index(slots[p.material_index]) for p in o.data.polygons]
    o.data.materials.clear()
    for m in uniq: o.data.materials.append(m)
    for p,i in zip(o.data.polygons,idx): p.material_index=i
    bpy.ops.object.shade_smooth_by_angle(angle=radians(42))
    return o
# ---------- 길이 늘리기 (앞문은 기둥 뒤쪽을 늘려 창과 문이 함께 커진다) ----------
WIDE=1.14   # 앞에서 본 너비
LONG_F,LONG_R=.55,.75
def longer(x):
    return x-(LONG_F+LONG_R)/2+LONG_F*max(0,min(1,(x-.22)/.25))+LONG_R*max(0,min(1,(x-.47)/1.27))
bpy.context.view_layer.update()
for o in {o for group in parts.values() for o in group}:
    o.data.transform(o.matrix_world); o.matrix_world=Matrix.Identity(4)
    for v in o.data.vertices: v.co.y*=WIDE; v.co.x=longer(v.co.x); v.co.z=up(v.co.z)
    o.data.update()
final=[join(parts['Body'],'Body',V((0,0,0))),join(parts['Door'],'Door',V((longer(-1.42),-1.74*WIDE,1.2))),join(parts['RearDoor'],'RearDoor',V((longer(1.80),1.74*WIDE,1.2)))]
for n,x,y in (('WheelFrontL',FW,-1.60),('WheelFrontR',FW,1.60),('WheelRearL',RW,-1.63),('WheelRearR',RW,1.63)): final.append(wheel(n,longer(x),y*WIDE))
tri=sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in final)
co=[o.matrix_world@V(c) for o in final for c in o.bound_box]
print('SUV tri',tri,'mats',len(mats),'size',[round(max(c[i] for c in co)-min(c[i] for c in co),2) for i in range(3)],'low',round(min(c.z for c in co),3))
bpy.ops.object.select_all(action='DESELECT')
for o in final: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(root/'shop3d/models/lux_suv_gold.glb'),export_format='GLB',use_selection=True,export_apply=True,export_vertex_color='NONE')

if 'render' in sys.argv:
    scene.render.engine='CYCLES'; scene.cycles.samples=24; scene.cycles.use_denoising=True
    scene.render.resolution_x,scene.render.resolution_y=900,640; scene.view_settings.view_transform='Standard'
    w=scene.world=bpy.data.worlds.new('w'); w.use_nodes=True; next(n for n in w.node_tree.nodes if n.type=='BACKGROUND').inputs[0].default_value=(.75,.82,.95,1); next(n for n in w.node_tree.nodes if n.type=='BACKGROUND').inputs[1].default_value=.75
    sun=bpy.data.objects.new('s',bpy.data.lights.new('s','SUN')); sun.data.energy=2.6; sun.data.angle=.1; sun.rotation_euler=(radians(42),radians(-18),radians(-35)); scene.collection.objects.link(sun)
    bpy.ops.mesh.primitive_plane_add(size=80); g=bpy.data.materials.new('g'); g.use_nodes=True; next(n for n in g.node_tree.nodes if n.type=='BSDF_PRINCIPLED').inputs[0].default_value=(.42,.44,.46,1); bpy.context.object.data.materials.append(g)
    cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); scene.collection.objects.link(cam); scene.camera=cam; cam.data.lens=60
    for name,at in (('front',(-13,-11,8)),('back',(13,-11,8)),('nose',(-17,-3.5,3.4)),('open',(-4,-17,6))):
        if name=='open':
            final[1].rotation_euler.z=radians(-62)
        cam.location=at; cam.rotation_euler=(V((0,0,1.5))-V(at)).to_track_quat('-Z','Y').to_euler()
        scene.render.filepath=str(root/('.godot/suv_%s.png'%name)); bpy.ops.render.render(write_still=True)
