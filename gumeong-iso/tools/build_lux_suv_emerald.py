"""각진 고급 SUV (에메랄드색, 연한 금색 장식). Blender 5 배경 실행: blender -b -P tools/build_lux_suv_emerald.py [-- render]
앞은 -X, 고도의 +Z 는 블렌더의 -Y. 노드 이름과 문 경첩은 luxury_sedan.glb 와 같다."""
import bpy, bmesh, sys
from math import *
from mathutils import Vector as V, Matrix
from mathutils.bvhtree import BVHTree
from pathlib import Path
root=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
GOLD,LOWC,BLACK,TRIM,SILVER,GLASS,TIRE,LAMP,RED,CREAM,DARK='17604f','17604f','1b1b22','e0c68e','e0c68e','1c2836','1b1b20','fffdee','d8202c','f1e3cb','2b211f'
SEAT='a9653f'
SHINE={SEAT:(.6,0),LOWC:(.14,.12),GOLD:(.16,.18),BLACK:(.16,.1),TRIM:(.24,.25),SILVER:(.25,.15),GLASS:(.08,.1),TIRE:(.75,0),LAMP:(.2,0),RED:(.2,0),CREAM:(.6,0),DARK:(.8,0)}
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
L=4.1; FW,RW,WR,AR=-2.74,2.76,.85,.95
KK=WR/.89
# 바퀴 위 몸집: 문 아래쪽만 위로 늘린다
TALL=.24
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
    dw=corner(f,.40)*.62+corner(r,.42)*.6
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
lower.data.materials.append(mat(LOWC)); lower.data.materials.append(mat(GOLD)); lower.data.materials.append(mat(DARK))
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
    xf=lerp(-1.50,-.50,t**1.05)+d*.7; xr=lerp(3.98,3.74,t**1.05)-d*.5; w=lerp(1.69,1.52,t**1.15)-d*.55
    rows.append([((xf+xr)/2+(xr-xf)/2*a,w*b,z) for a,b in ring(64,5.2)])
m=[((xf+xr)/2+(p[0]-(xf+xr)/2)*.55,p[1]*.55,B1+.035) for p in rows[-1]]
rows.append(m)
# 지붕은 뒤로 갈수록 완만하게 내려간다
rows=[[(x,y,z-.05*ss(.6,3.5,x)*max(0,min(1,(z-B0-.3)/.7))) for x,y,z in r] for r in rows]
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
PIL=V((-1.02,0,2.28)); PILN=V((.74,0,-.66)).normalized()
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
        ([(-.93,2.28),(-.26,3.02),(.4705,3.025),(.4705,2.28)],[(-.76,2.33),(-.22,2.965),(.41,2.97),(.41,2.33)],d1),
        ([(.4695,2.28),(.4695,3.025),(1.8005,2.985),(1.8005,2.28)],[(.53,2.33),(.53,2.97),(1.74,2.93),(1.74,2.33)],d2),
        ([(1.7995,2.28),(1.7995,2.985),(3.22,2.965),(3.36,2.31)],[(1.86,2.34),(1.86,2.925),(3.17,2.905),(3.28,2.37)],'Body')):
        patch(side,rounded(band,.03,2),BLACK,.012,to=to); patch(side,rounded(glass,.09,3),GLASS,.026,to=to)
        line(side,[band[0],band[-1]],.026,SILVER,False,to=to,off=.025)
        if band[0][0]<-.5: line(side,[band[0],band[1],band[2]],.026,SILVER,False,to=to,off=.025)
        elif band[0][0]<1: line(side,[band[1],band[2]],.026,SILVER,False,to=to,off=.025)
        else: line(side,band[1:],.026,SILVER,False,to=to,off=.025)
WS=rounded([(-1.33,2.24),(1.33,2.24),(1.28,3.15),(-1.28,3.15)],.13)   # 지붕 바로 밑까지
patch('-x',WS,GLASS,.02,step=.08); line('-x',WS,.028,BLACK,step=.06)
RS=rounded([(-1.32,2.26),(1.32,2.26),(1.24,2.80),(-1.24,2.80)],.14)
patch('+x',RS,GLASS,.02); line('+x',RS,.028,BLACK)
SR=rounded([(-0.14,-1.01),(2.24,-0.97),(2.24,0.97),(-0.14,1.01)],.2)
patch('+z',SR,GLASS,.012,step=.3); line('+z',SR,.02,BLACK)
for s in (-1,1): tube([V((x,s*1.31,drop('+z',x,s*1.31,0).z+h)) for x,h in ((-.02,-.02),(.18,.07),(.9,.085),(1.7,.085),(2.9,.07),(3.12,-.02))],.036,SILVER,False)

# ---------- 앞 ----------
def hug(o,k):   # 옆으로 휘는 곳에서도 차 겉면 위로 고르게 뜨게 한다
    for v in o.data.vertices:
        q=bvh.find_nearest(v.co); n=q[1] if q[1].x<.2 else -q[1]
        v.co+=n*k
    o.data.update()
G=rounded([(-.98,1.90),(.98,1.90),(.98,1.10),(-.98,1.10)],.12,6)
patch('-x',G,TIRE,.02)
for k in range(5): line('-x',[(-.91,1.21+k*.145),(.91,1.21+k*.145)],.036,SILVER,False,off=.05)
line('-x',G,.034,TRIM,off=.03,res=3)
for s in (-1,1):
    # 네모난 보석 같은 불: 테두리 불빛 안에 작은 불 네 개
    H=rounded([(s*1.10,1.90),(s*1.70,1.90),(s*1.70,1.36),(s*1.10,1.36)],.09)
    patch('-x',H,TIRE,.03,step=.1); line('-x',H,.026,TRIM,off=.04)
    line('-x',rounded([(s*1.18,1.83),(s*1.62,1.83),(s*1.62,1.43),(s*1.18,1.43)],.06),.022,LAMP,off=.05)
    for y in (1.31,1.49):
        for z in (1.54,1.72): patch('-x',rounded([(s*(y-.065),z+.065),(s*(y+.065),z+.065),(s*(y+.065),z-.065),(s*(y-.065),z-.065)],.03,3),LAMP,.07,step=.07)
    A=rounded([(s*.62,1.00),(s*1.62,1.00),(s*1.58,.80),(s*.70,.80)],.07)
    hug(patch('-x',A,TIRE,.015,step=.05),.03); hug(line('-x',A,.018,SILVER,off=.02,step=.05),.03)
    line('-x',[(s*1.10,.90),(s*1.52,.90)],.024,LAMP,False,off=.075)
tube([drop('-x',y,.64,.05) for y in [-1.5+3.0*i/24 for i in range(25)]],.06,SILVER,False)
patch('-x',rounded([(-.32,.60),(.32,.60),(.32,.74),(-.32,.74)],.03),CREAM,.13)
# ---------- 뒤 ----------
for s in (-1,1):
    T=rounded([(s*1.34,1.92),(s*1.66,1.92),(s*1.66,1.24),(s*1.34,1.24)],.08)
    patch('+x',T,TIRE,.02); line('+x',T,.024,TRIM,off=.03)
    for z in (1.41,1.58,1.75): patch('+x',rounded([(s*1.40,z+.065),(s*1.60,z+.065),(s*1.60,z-.065),(s*1.40,z-.065)],.03,3),RED,.05,step=.1)
    E=rounded([(s*.70,.60),(s*1.25,.60),(s*1.22,.80),(s*.74,.80)],.07)
    patch('+x',E,TIRE,.03); line('+x',E,.03,SILVER,off=.05)
line('+x',[(-1.24,1.78),(1.24,1.78)],.026,TRIM,False,off=.03)
patch('+x',rounded([(-.36,1.40),(.36,1.40),(.36,1.58),(-.36,1.58)],.05),CREAM,.03)
line('+x',[(-1.24,1.06),(1.24,1.06)],.024,SILVER,False,off=.02)
W=[]
for x,z,h,w in ((3.30,3.12,.03,1.10),(3.55,3.13,.05,1.19),(3.80,3.12,.05,1.22),(3.96,3.11,.035,1.21),(4.02,3.105,.012,1.18)):
    W.append([(x-.12*abs(a)**3,w*a,z+h*b-.05*abs(a)**3) for a,b in ring(48,3.4)])
parts['Body'].append(obj(loft(W),'wing',GOLD))
ball((3.0,0,drop('+z',3.0,0,0).z+.02),(.17,.04,.10),BLACK,seg=12)
# ---------- 옆 ----------
for side,s in (('-y',-1),('+y',1)):
    for x in (FW,RW):
        tube([V((x+AR*cos(a),drop(side,x+AR*1.03*cos(a),un(WR+AR*1.03*sin(a)),0).y,un(WR+AR*sin(a)))) for a in [lerp(-.22,pi+.22,i/26) for i in range(27)]],.03,SILVER,False)
    front,rear=('Door','Body') if s<0 else ('Body','RearDoor')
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
        box((x,s*.68,1.12),(.85,1.0,.34),SEAT,.12); box((x+.42,s*.68,1.72),(.28,1.0,1.1),SEAT,.12); box((x+.45,s*.68,2.42),(.2,.5,.28),SEAT,.08)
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
    for k in range(12):
        a=tau*k/12; bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1)
        for v in bm.verts:
            o=v.co.x>0; r=.69 if o else .10; w=(.17 if o else .07)*v.co.y; h=(.275 if o else .30) if v.co.z>0 else .15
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
print('EMERALD tri',tri,'mats',len(mats),'size',[round(max(c[i] for c in co)-min(c[i] for c in co),2) for i in range(3)],'low',round(min(c.z for c in co),3))
bpy.ops.object.select_all(action='DESELECT')
for o in final: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(root/'shop3d/models/lux_suv_emerald.glb'),export_format='GLB',use_selection=True,export_apply=True,export_vertex_color='NONE')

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
        scene.render.filepath=str(root/('.godot/emerald_%s.png'%name)); bpy.ops.render.render(write_still=True)
