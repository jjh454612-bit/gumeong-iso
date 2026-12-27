"""손님 차 여러 종류. Blender 5 배경 실행: blender -b -P tools/build_guest_cars.py -- [이름…] [render]
앞은 -X, 고도의 +Z 는 블렌더의 -Y. 최상위 노드는 Body 와 바퀴 넷. 칠 재질 이름은 paint(차체)·roof(지붕)라 게임에서 색을 바꿔 입힌다.
실제 차를 본뜨지 않은 우리 게임 차: 통통한 몸집, 넓은 유리, 상표 없음 (대표님 취향 2026-12-23)"""
import bpy, bmesh, sys
from math import *
from mathutils import Vector as V, Matrix
from mathutils.bvhtree import BVHTree
from pathlib import Path
root=Path(__file__).resolve().parents[1]
PAINT,ROOF,BLACK,SILVER,GLASS,TIRE,LAMP,RED,AMBER,CREAM,DARK='paint','roof','24252b','c9ced6','22303f','1b1b20','fffdee','d8202c','ff9d2e','f1e3cb','2b211f'
SHINE={PAINT:(.2,.05),ROOF:(.2,.05),BLACK:(.45,.05),SILVER:(.28,.2),GLASS:(.08,.1),TIRE:(.75,0),LAMP:(.2,0),RED:(.2,0),AMBER:(.3,0),CREAM:(.6,0),DARK:(.8,0)}
# z 는 땅에서 잰 높이. hood: 차체 윗선 (x,z) 점들, cabin: 유리집 (앞아래x, 앞위x, 뒤위x, 뒤아래x, 지붕z, 아래폭, 위폭)
CARS={
 'sedan':dict(L=4.5,W=1.86,wheels=(-2.95,2.85),R=.80,lo=.46,hood=[(-4.5,1.78),(-3.9,1.92),(-2.0,2.10),(2.9,2.16),(4.5,2.06)],cabin=(-1.95,-.70,1.75,3.15,3.16,1.80,1.56),pillars=(.42,),seams=(-1.55,.42,1.80),tail=.74,paint='4f8fc9',roof='4f8fc9',nose=.34,spokes=10,face='pill'),
 'mini':dict(L=3.25,W=1.66,wheels=(-2.10,2.10),R=.70,lo=.44,hood=[(-3.25,1.72),(-2.7,1.88),(-1.6,2.02),(2.2,2.08),(3.25,2.0)],cabin=(-1.95,-1.02,2.35,3.02,3.42,1.62,1.46),pillars=(.55,),seams=(-1.35,.62),paint='f2b63c',roof='f2b63c',nose=.46,spokes=6,face='egg'),
 'suv':dict(L=4.4,W=1.92,wheels=(-2.85,2.80),R=.92,lo=.62,hood=[(-4.4,2.12),(-3.8,2.28),(-1.9,2.42),(3.0,2.46),(4.4,2.38)],cabin=(-1.98,-1.05,3.45,4.05,3.78,1.86,1.68),pillars=(.40,1.98),seams=(-1.55,.40,1.98),paint='5d8a5f',roof='5d8a5f',nose=.32,spokes=5,face='square',rails=1,clad=1),
 'van':dict(L=4.7,W=1.94,wheels=(-3.15,2.95),R=.80,lo=.50,hood=[(-4.7,1.86),(-4.2,2.06),(-3.2,2.26),(3.5,2.30),(4.7,2.24)],cabin=(-3.62,-2.45,4.12,4.52,4.22,1.90,1.70),pillars=(-.92,1.30),seams=(-2.55,-.92,1.30),paint='f4f1ea',roof='f4f1ea',nose=.36,spokes=8,face='wide',slide=1),
 'pickup':dict(L=5.0,W=1.96,wheels=(-3.25,3.05),R=.96,lo=.68,hood=[(-5.0,2.18),(-4.4,2.34),(-2.3,2.48),(1.6,2.52),(5.0,2.50)],cabin=(-2.30,-1.38,1.02,1.42,3.88,1.88,1.66),pillars=(-.02,),seams=(-1.85,-.02,1.30),paint='c4513f',roof='c4513f',nose=.30,spokes=6,face='bars',clad=1,bed=(1.72,4.72)),
 'coupe':dict(L=4.4,W=1.92,wheels=(-2.80,2.75),R=.80,lo=.40,hood=[(-4.4,1.62),(-3.8,1.86),(-2.8,2.00),(-1.7,2.04),(2.8,2.16),(4.4,2.08)],cabin=(-1.75,-.15,1.35,3.45,2.96,1.74,1.42),pillars=(),seams=(-1.35,1.25),tail=.80,paint='7a5bb8',roof='7a5bb8',nose=.40,spokes=10,face='slim',wing=1),
 'camper':dict(L=4.8,W=1.96,wheels=(-3.15,3.0),R=.82,lo=.52,hood=[(-4.8,1.90),(-4.3,2.10),(-3.2,2.30),(3.5,2.34),(4.8,2.30)],cabin=(-3.70,-2.75,4.30,4.62,4.36,1.92,1.76),pillars=(-1.05,1.25),seams=(-2.6,-1.05,1.25),paint='58b5a8',roof='fbf4e4',nose=.46,spokes=6,face='egg',slide=1,two=1,rack=1),
}
mats={}
def mat(c):
    if c not in mats:
        m=mats[c]=bpy.data.materials.new(c); m.use_nodes=True
        p=next(n for n in m.node_tree.nodes if n.type=='BSDF_PRINCIPLED').inputs
        h=S.get(c,c); col=[((int(h[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4)]+[1]
        p['Base Color'].default_value=m.diffuse_color=col
        p['Roughness'].default_value,p['Metallic'].default_value=SHINE[c]
        if c in (LAMP,RED,AMBER): p['Emission Color'].default_value=col; p['Emission Strength'].default_value=.55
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

def tree(objs):
    v,f=[],[]
    for o in objs:
        n=len(v); v+=[tuple(p.co) for p in o.data.vertices]; f+=[[i+n for i in q.vertices] for q in o.data.polygons]
    return BVHTree.FromPolygons(v,f)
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
def patch(side,poly,c,off=.02,step=None,to='Body',deep=.06):
    step=step or S.get('step',.26)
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
    cu=bpy.data.curves.new('t','CURVE'); cu.dimensions='3D'; cu.bevel_depth=r; cu.bevel_resolution=0 if r<.04 else 1; cu.use_fill_caps=True
    s=cu.splines.new('POLY'); s.points.add(len(pts)-1); s.use_cyclic_u=closed
    for p,q in zip(s.points,pts): p.co=(*q,1)
    o=bpy.data.objects.new('t',cu); scene.collection.objects.link(o)
    me=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
    o=bpy.data.objects.new('t',me); scene.collection.objects.link(o); me.materials.clear(); me.materials.append(mat(c)); me.shade_smooth()
    parts[to].append(o); return o
def line(side,poly,r,c,closed=True,to='Body',off=.01,step=.22,res=2):
    return tube([drop(side,p[0],p[1],off) for p in dense(poly,step,closed)],r,c,closed,to,res)
def ball(at,size,c,to='Body',seg=16,rot=(0,0,0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg,ring_count=seg//2,location=at,rotation=rot); o=bpy.context.object
    o.scale=size; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True); o.data.materials.append(mat(c)); o.data.shade_smooth(); parts[to].append(o); return o
def box(at,size,c,r=.06,to='Body'):
    bpy.ops.mesh.primitive_cube_add(size=1,location=at); o=bpy.context.object; o.scale=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); o.data.materials.append(mat(c))
    m=o.modifiers.new('b','BEVEL'); m.width=r; m.segments=2; bpy.ops.object.modifier_apply(modifier='b'); o.data.shade_smooth_by_angle(angle=radians(50)) if hasattr(o.data,'shade_smooth_by_angle') else o.data.shade_smooth(); parts[to].append(o); return o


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

def curve(pts,x):
    for (a,p),(b,q) in zip(pts,pts[1:]):
        if x<=b: return lerp(p,q,ss(a,b,x) if False else max(0,min(1,(x-a)/(b-a))))
    return pts[-1][1]
def soft(pts,x): return sum(curve(pts,x+d*.12)*w for d,w in ((-2,1),(-1,2),(0,3),(1,2),(2,1)))/9
def bump(x,c,w): return exp(-(abs(x-c)/w)**3.2)

def wheel(name,x,y,R,n):
    s=-1 if y<0 else 1; got=[]; KK=R/.89
    def lathe(prof,c,n=20):
        bm=bmesh.new(); vs=[[bm.verts.new((KK*r*cos(tau*i/n),yy*s,KK*r*sin(tau*i/n))) for i in range(n)] for r,yy in prof]
        for a,b in zip(vs,vs[1:]):
            for i in range(n): bm.faces.new((a[i],a[(i+1)%n],b[(i+1)%n],b[i]))
        if prof[-1][0]>.001: bm.faces.new(vs[-1])
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces); got.append(obj(bm,'w',c))
    lathe([(.6,-.29),(.80,-.29),(.865,-.22),(.89,-.1),(.89,.12),(.865,.22),(.82,.28),(.70,.295),(.64,.24)],TIRE,24)
    lathe([(.66,.26),(.655,.30),(.63,.31),(.61,.29),(.58,.18)],SILVER,24)
    lathe([(.60,.18),(.56,.08),(.12,.07)],TIRE)
    for k in range(n):
        a=tau*k/n; bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1)
        for v in bm.verts:
            o=v.co.x>0; r=.61 if o else .10; w=(1.25/n+.03 if o else .10)*v.co.y; h=(.275 if o else .30) if v.co.z>0 else .13
            v.co=V((KK*(r*cos(a)-w*sin(a)),h*s,KK*(r*sin(a)+w*cos(a))))
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.normal_update(); bmesh.ops.delete(bm,geom=[f for f in bm.faces if all(abs(v.co.y)<.14 for v in f.verts)],context='FACES_ONLY')
        got.append(obj(bm,'sp',SILVER))
    lathe([(.18,.12),(.18,.31),(.14,.345),(.0005,.36)],SILVER,12)
    return join(got,name,V((x,y,R)),False)

PALETTE=(BLACK,SILVER,TIRE,AMBER,CREAM,DARK)
def merge(final):
    """칠·유리·전조등·뒷등만 따로 두고 나머지 색은 색판 한 장으로 합친다"""
    im=bpy.data.images.new('palette',len(PALETTE)*4,4); px=[]
    for y in range(4):
        for c in PALETTE:
            px+=[int(c[i:i+2],16)/255 for i in (0,2,4)]+[1]; px+=px[-4:]*3
    im.pixels=px; im.pack()
    rest=bpy.data.materials.new('rest'); rest.use_nodes=True; nt=rest.node_tree
    p=next(n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'); p.inputs['Roughness'].default_value=.45; p.inputs['Metallic'].default_value=.05
    t=nt.nodes.new('ShaderNodeTexImage'); t.image=im; t.interpolation='Closest'; nt.links.new(t.outputs[0],p.inputs['Base Color'])
    for o in final:
        me=o.data; names=[m.name for m in me.materials]; uv=me.uv_layers.active or me.uv_layers.new(name='uv'); keep=[]; to=[]
        for n in names:
            m=rest if n in PALETTE else mats[PAINT] if n==ROOF and S['roof']==S['paint'] else mats[n]
            if m not in keep: keep.append(m)
            to.append(keep.index(m))
        for q in me.polygons:
            n=names[q.material_index]; u=((PALETTE.index(n)+.5)/len(PALETTE),.5) if n in PALETTE else (0,0)
            for l in q.loop_indices: uv.data[l].uv=u
        idx=[to[q.material_index] for q in me.polygons]
        me.materials.clear()
        for m in keep: me.materials.append(m)
        for q,i in zip(me.polygons,idx): q.material_index=i

def build(kind):
    global S,scene,bvh,parts
    S=CARS[kind]; bpy.ops.wm.read_factory_settings(use_empty=True); mats.clear(); globals()['scene']=bpy.context.scene
    parts={'Body':[]}
    L,W,R,lo0=S['L'],S['W'],S['R'],S['lo']; FW,RW=S['wheels']; AR=R+.10; clad=S.get('clad')
    top=lambda x: soft(S['hood'],x)
    half=lambda x: W-.10+.10*bump(x,FW,1.1)+.10*bump(x,RW,1.15)
    # ---------- 아래 차체 ----------
    xs=[-L+.75*(1-cos(pi/2*t/6)) for t in range(7)]+[lerp(-L+.75,L-.7,i/20) for i in range(1,20)]+[L-.7*(1-cos(pi/2*(6-t)/6)) for t in range(7)]
    rows=[]
    for x in xs:
        f,r=x+L,L-x; nose=S['nose']
        dw=corner(f,nose)*.62+corner(r,.40)*.6; dz=corner(f,.28)+corner(r,.18)
        lo=lo0+.12*(1-ss(-L+.1,-L+1,x))+.12*ss(L-1,L-.1,x); hi=top(x); zc,hz=(hi+lo)/2,(hi-lo)/2-dz*.75; mid=lerp(lo0,hi,.42)
        rows.append([(x,(half(x)-dw)*a*(1-.035*exp(-((zc+hz*b-mid)/.32)**2)),zc+hz*b) for a,b in ring(36,6.0)])
    lower=obj(loft(rows),'lower',PAINT); lower.data.materials.append(mat(DARK))
    def cut(make):
        make(); c=bpy.context.object; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True); c.data.materials.append(mat(DARK))
        m=lower.modifiers.new('b','BOOLEAN'); m.object=c; m.operation='DIFFERENCE'; m.solver='EXACT'
        bpy.context.view_layer.objects.active=lower; bpy.ops.object.modifier_apply(modifier='b'); bpy.data.objects.remove(c)
    for x in (FW,RW):
        for s in (-1,1): cut(lambda: bpy.ops.mesh.primitive_cylinder_add(vertices=28,radius=AR,depth=1.2,location=(x,s*(W-.02),R),rotation=(pi/2,0,0)))
    bed=S.get('bed')
    if bed: cut(lambda: bpy.ops.mesh.primitive_cube_add(size=1,location=((bed[0]+bed[1])/2,0,2.35),scale=(bed[1]-bed[0],(W-.30)*2,1.7)))
    # ---------- 유리집 ----------
    a0,a1,b1,b0,TOP,w0,w1=S['cabin']; B0=min(top(a0+.2),top(b0-.2))-.12
    rows=[]
    for z in [lerp(B0,TOP-.34,i/4) for i in range(4)]+[TOP-.34*(1-sin(pi/2*t/5)) for t in range(6)]:
        t=(z-B0)/(TOP-B0); d=corner(TOP-z,.34)
        xf=lerp(a0,a1,t**1.05)+d*.75; xr=lerp(b0,b1,t**1.05)-d*.6; w=lerp(w0,w1,t**1.15)-d*.55
        rows.append([((xf+xr)/2+(xr-xf)/2*a,w*b,z) for a,b in ring(36,5.4)])
    rows.append([((xf+xr)/2+(p[0]-(xf+xr)/2)*.55,p[1]*.55,TOP+.035) for p in rows[-1]])
    cabin=obj(loft(rows),'cabin',ROOF)
    parts['Body']+=[lower,cabin]; bvh=globals()['bvh']=tree([lower,cabin])
    # ---------- 유리 ----------
    zb=max(top(x) for x in (a0,0,b0))+.10; zt=TOP-.24
    if S.get('two'): zb+=.04
    fx=lambda z: lerp(a0,a1,((z-B0)/(TOP-B0))**1.05); rx=lambda z: lerp(b0,b1,((z-B0)/(TOP-B0))**1.05)
    edge=[(lambda z:fx(z)+.40)]+[(lambda z,p=p:p) for p in S['pillars']]+[(lambda z:rx(z)-S.get('tail',.34))]
    for side in ('-y','+y'):
        patch(side,rounded([(edge[0](zb),zb),(edge[0](zt),zt),(edge[-1](zt),zt),(edge[-1](zb),zb)],.12,4),BLACK,.012)
        for i,(p,q) in enumerate(zip(edge,edge[1:])):
            g=.06; patch(side,rounded([(p(zb+g)+g+.02*(i==0),zb+g),(p(zt-g)+g,zt-g),(q(zt-g)-g,zt-g),(q(zb+g)-g-.02,zb+g)],.10,4),GLASS,.026)
    wy=lambda z: lerp(w0,w1,((z-B0)/(TOP-B0))**1.15)
    zf=max(top(lerp(-L,fx(zb),i/20)) for i in range(21))+.13; zh=TOP-.13
    WS=rounded([(-wy(zf)+.22,zf),(wy(zf)-.22,zf),(wy(zh)-.24,zh),(-wy(zh)+.24,zh)],.14)
    patch('-x',WS,GLASS,.03,step=.11); line('-x',WS,.034,BLACK,off=.02,step=.14)
    for y in (-.75,.25): line('-x',[(y,zf+.03),(y+.62,zf+.20)],.018,TIRE,False,off=.05)
    zr=top(b0-.1)+.14; zq=TOP-(.30 if TOP-zr>.9 else .22)
    RS=rounded([(-wy(zr)+.26,zr),(wy(zr)-.26,zr),(wy(zq)-.26,zq),(-wy(zq)+.26,zq)],.14)
    patch('+x',RS,GLASS,.03,step=.11); line('+x',RS,.034,BLACK,off=.02,step=.16)
    # ---------- 얼굴 ----------
    h=top(-L+.45); face=S['face']; low=lo0+.22
    def lampbox(side,poly,c,rim=SILVER): patch(side,poly,TIRE,.03,step=.07); line(side,poly,.024,rim,off=.04,step=.07)
    def disc(side,y,z,r,c,off,n=20): return patch(side,[(y+r*cos(tau*i/n),z+r*sin(tau*i/n)) for i in range(n)],c,off,step=.09)
    E=W-.52
    if face=='egg':   # 세로로 긴 달걀 눈과 볼터치, 웃는 입
        for s in (-1,1):
            for a,b,c,off in ((.23,.36,SILVER,.05),(.17,.29,LAMP,.09)): patch('-x',[(s*(E-.02)+a*cos(tau*i/20),h-.48+b*sin(tau*i/20)) for i in range(20)],c,off,step=.09)
            disc('-x',s*(E-.40),h-.80,.09,AMBER,.05,14)
        smile=[(-.62+1.24*i/10,h-.62-.16*sin(pi*i/10)) for i in range(11)]; line('-x',smile,.045,SILVER,False,off=.04)
        patch('-x',rounded([(-.72,low+.38),(.72,low+.38),(.62,low+.10),(-.62,low+.10)],.12),TIRE,.025)
    elif face=='pill':
        for s in (-1,1):
            H=rounded([(s*(E-.52),h-.24),(s*(E+.24),h-.20),(s*(E+.24),h-.52),(s*(E-.46),h-.50)],.13); lampbox('-x',H,LAMP)
            patch('-x',rounded([(s*(E-.38),h-.31),(s*(E+.13),h-.28),(s*(E+.13),h-.43),(s*(E-.36),h-.42)],.06),LAMP,.07,step=.08)
        G=rounded([(-.66,h-.28),(.66,h-.28),(.58,h-.62),(-.58,h-.62)],.12); patch('-x',G,TIRE,.025); line('-x',G,.03,SILVER,off=.035)
        for z in (h-.40,h-.51): line('-x',[(-.54,z),(.54,z)],.022,SILVER,False,off=.05)
        patch('-x',rounded([(-1.0,low+.30),(1.0,low+.30),(.9,low+.04),(-.9,low+.04)],.09),TIRE,.025)
    elif face=='square':
        for s in (-1,1):
            H=rounded([(s*(E-.26),h-.26),(s*(E+.24),h-.26),(s*(E+.24),h-.72),(s*(E-.26),h-.72)],.11); lampbox('-x',H,LAMP)
            for z in (h-.38,h-.60): patch('-x',rounded([(s*(E-.16),z+.07),(s*(E+.14),z+.07),(s*(E+.14),z-.07),(s*(E-.16),z-.07)],.05),LAMP,.07,step=.08)
        G=rounded([(-.92,h-.30),(.92,h-.30),(.92,h-.70),(-.92,h-.70)],.14); patch('-x',G,TIRE,.025); line('-x',G,.034,SILVER,off=.035)
        line('-x',[(-.76,h-.50),(.76,h-.50)],.075,PAINT,False,off=.04)
        patch('-x',rounded([(-1.25,low+.42),(1.25,low+.42),(1.10,low-.02),(-1.10,low-.02)],.10),BLACK,.05)
    elif face=='wide':
        for s in (-1,1):
            H=rounded([(s*(E-.30),h-.24),(s*(E+.26),h-.18),(s*(E+.26),h-.74),(s*(E-.12),h-.66)],.14); lampbox('-x',H,LAMP)
            disc('-x',s*(E+.05),h-.42,.13,LAMP,.07)
        G=rounded([(-.98,h-.36),(.98,h-.36),(.86,h-.58),(-.86,h-.58)],.10); patch('-x',G,TIRE,.025); line('-x',[(-.86,h-.47),(.86,h-.47)],.028,SILVER,False,off=.05)
        patch('-x',rounded([(-1.1,low+.32),(1.1,low+.32),(1.0,low+.04),(-1.0,low+.04)],.09),TIRE,.025)
    elif face=='bars':
        for s in (-1,1):
            H=rounded([(s*(E-.12),h-.24),(s*(E+.26),h-.24),(s*(E+.26),h-.84),(s*(E-.12),h-.84)],.10); lampbox('-x',H,LAMP)
            patch('-x',rounded([(s*(E-.02),h-.33),(s*(E+.16),h-.33),(s*(E+.16),h-.58),(s*(E-.02),h-.58)],.05),LAMP,.07,step=.08)
            patch('-x',rounded([(s*(E-.02),h-.64),(s*(E+.16),h-.64),(s*(E+.16),h-.76),(s*(E-.02),h-.76)],.04),AMBER,.07,step=.08)
        G=rounded([(-1.16,h-.24),(1.16,h-.24),(1.16,h-.84),(-1.16,h-.84)],.12); patch('-x',G,TIRE,.025); line('-x',G,.04,SILVER,off=.035)
        for z in (h-.42,h-.66): line('-x',[(-1.08,z),(1.08,z)],.055,SILVER,False,off=.05)
        patch('-x',rounded([(-1.35,low+.40),(1.35,low+.40),(1.2,low-.02),(-1.2,low-.02)],.10),BLACK,.06)
        for s in (-1,1): ball(drop('-x',s*.85,low+.18,.06),(.06,.13,.13),LAMP,seg=14)
    elif face=='slim':
        for s in (-1,1):
            H=rounded([(s*(E-.62),h-.34),(s*(E+.26),h-.16),(s*(E+.26),h-.36),(s*(E-.50),h-.48)],.07); lampbox('-x',H,LAMP,BLACK)
            line('-x',[(s*(E-.46),h-.41),(s*(E+.18),h-.27)],.035,LAMP,False,off=.07)
        patch('-x',rounded([(-.95,low+.42),(.95,low+.42),(1.2,low+.02),(-1.2,low+.02)],.12),TIRE,.025)
        line('-x',[(-.95,low+.22),(.95,low+.22)],.025,SILVER,False,off=.05)
    for s in (-1,1):   # 깜빡이
        if face in ('pill','slim','wide'): patch('-x',rounded([(s*(E-.12),low+.26),(s*(E+.16),low+.26),(s*(E+.16),low+.12),(s*(E-.12),low+.12)],.05),AMBER,.04,step=.08)
    pz=low+.14; patch('-x',rounded([(-.32,pz+.09),(.32,pz+.09),(.32,pz-.09),(-.32,pz-.09)],.03),CREAM,.10)
    # ---------- 뒤 ----------
    t=top(L-.45)
    for s in (-1,1):
        if face=='egg': 
            for a,b,c,off in ((.16,.32,SILVER,.03),(.115,.26,RED,.06)): patch('+x',[(s*(E+.05)+a*cos(tau*i/20),t-.50+b*sin(tau*i/20)) for i in range(20)],c,off,step=.09)
        elif face in ('pill','slim'):
            T=rounded([(s*(E-.55),t-.22),(s*(E+.24),t-.20),(s*(E+.24),t-.46),(s*(E-.48),t-.44)],.09); patch('+x',T,TIRE,.02); line('+x',[(s*(E-.42),t-.33),(s*(E+.14),t-.33)],.055,RED,False,off=.05)
        else:
            T=rounded([(s*(E-.02),t-.18),(s*(E+.27),t-.18),(s*(E+.27),t-.94),(s*(E-.02),t-.94)],.09); patch('+x',T,TIRE,.02)
            patch('+x',rounded([(s*(E+.05),t-.26),(s*(E+.20),t-.26),(s*(E+.20),t-.64),(s*(E+.05),t-.64)],.05),RED,.05,step=.08); patch('+x',rounded([(s*(E+.05),t-.70),(s*(E+.20),t-.70),(s*(E+.20),t-.86),(s*(E+.05),t-.86)],.04),AMBER,.05,step=.08)
    patch('+x',rounded([(-1.15,low+.24),(1.15,low+.24),(1.05,low),(-1.05,low)],.08),BLACK,.05)
    p=t-.66 if t-.66>low+.45 else low+.5
    patch('+x',rounded([(-.36,p+.10),(.36,p+.10),(.36,p-.10),(-.36,p-.10)],.04),CREAM,.03)
    line('+x',[(-.28,t-.36),(.28,t-.36)],.04,SILVER,False,off=.03)
    if bed:
        for s in (-1,1): box(((bed[0]+bed[1])/2,s*(W-.21),top(3)+.02),(bed[1]-bed[0]+.12,.20,.10),BLACK,.04)
        box((bed[1]+.12,0,top(4.7)+.01),(.18,(W-.3)*2,.10),BLACK,.04)
        for s in (-1,1): box((RW,s*(W-.62),1.74),(AR*2+.24,.74,.72),BLACK,.10)   # 바퀴집 덮개
        for i in range(7): box((lerp(bed[0]+.2,bed[1]-.2,i/6),0,1.52),(.12,(W-.36)*2,.05),BLACK,.02)
        for s in (-1,1): tube([V((bed[0]+.12,s*(W-.42),2.3)),V((bed[0]+.12,s*(W-.46),3.42)),V((bed[0]+.12,s*(W-.62),3.62))],.07,BLACK,False)
        tube([V((bed[0]+.12,-(W-.62),3.62)),V((bed[0]+.12,W-.62,3.62))],.07,BLACK,False)
    # ---------- 옆 ----------
    hx=lerp(low,top(0),.80)
    for side,s in (('-y',-1),('+y',1)):
        for x in (FW,RW):
            pts=[V((x+AR*cos(a),drop(side,x+AR*1.03*cos(a),R+AR*1.03*sin(a),0).y,R+AR*sin(a))) for a in [lerp(-.12,pi+.12,i/16) for i in range(17)]]
            tube(pts,.085 if clad else .035,BLACK if clad else PAINT,False)
        lw=lo0+.16
        for i,x in enumerate(S['seams']):
            zt2=top(x)-.02; z0=lw if min(abs(x-FW),abs(x-RW))>AR+.05 else R+sqrt(max(0,AR**2-min(abs(x-FW),abs(x-RW))**2))+.08
            line(side,[(x,z0),(x,zt2)],.014,TIRE,False,off=0,res=1)
        line(side,[(FW+AR+.12,lw),(RW-AR-.12,lw)],.10 if clad else .05,BLACK,False,off=0)
        for x in S['seams'][1:]:
            if kind=='coupe' and x!=S['seams'][-1]: continue
            q=drop(side,x-.26,hx,.03); box(q,(.30,.06,.075),SILVER if not clad else BLACK,.03)
        if S.get('slide'): line(side,[(S['seams'][2]+.05,hx+.16),(L-.55,hx+.16)],.022,TIRE,False,off=.0)
        if S.get('two'): line(side,[(a0+.5,top(0)-.03),(L-.5,top(0)-.03)],.035,SILVER,False,off=.0)
        mx=fx(zb)+.42; m=drop(side,mx,zb-.02,0)
        box(m+V((-.02,s*.24,.12)),(.24,.34,.28),ROOF if S.get('two') or kind=='mini' else PAINT,.1); box(m+V((.09,s*.24,.12)),(.08,.26,.20),GLASS,.03)
        tube([m+V((0,-s*.05,-.02)),m+V((0,s*.22,.05))],.05,BLACK,False)
    # ---------- 지붕 위 ----------
    if S.get('rails'):
        for s in (-1,1): tube([V((x,s*(w1-.24),drop('+z',x,s*(w1-.24),0).z+k)) for x,k in ((a1+.35,-.02),(a1+.55,.10),(.9,.12),(b1-.7,.10),(b1-.45,-.02))],.045,BLACK,False)
    if S.get('rack'):
        for x in (-1.6,.2,2.0,3.6): tube([V((x,y,TOP+.13)) for y in (-1.25,0,1.25)],.045,BLACK,False)
        for s in (-1,1): tube([V((-1.75,s*1.25,TOP+.13)),V((3.75,s*1.25,TOP+.13))],.05,BLACK,False)
        for i,(x,c) in enumerate(((-.7,CREAM),(1.1,DARK))): box((x,-.35+.5*i,TOP+.38),(1.3,1.2,.42),c,.12)
        tube([V((2.55,-.75,TOP+.30)),V((2.55,.75,TOP+.30))],.17,AMBER,False)
    if S.get('wing'):
        Wg=[[(x-.12*abs(a)**3,w*a,top(4)+z+hh*b) for a,b in ring(24,3.4)] for x,z,hh,w in ((3.55,.02,.012,1.30),(3.9,.07,.05,1.42),(4.2,.12,.05,1.44),(4.36,.13,.012,1.40))]
        parts['Body'].append(obj(loft(Wg),'tail',PAINT))
    if kind in ('mini','sedan','suv','van'): ball((b1-.35,0,drop('+z',b1-.35,0,0).z+.02),(.15,.035,.09),BLACK,seg=12)
    bpy.context.view_layer.update()
    for o in parts['Body']: o.data.transform(o.matrix_world); o.matrix_world=Matrix.Identity(4)
    final=[join(parts['Body'],'Body',V((0,0,0)))]
    for n,x,s in (('WheelFrontL',FW,-1),('WheelFrontR',FW,1),('WheelRearL',RW,-1),('WheelRearR',RW,1)): final.append(wheel(n,x,s*(W-.27),R,S['spokes']))
    merge(final)
    print('PARTS',kind,[(o.name,sum(len(p.vertices)-2 for p in o.data.polygons),len(o.data.materials)) for o in final[:2]])
    tri=sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in final); bpy.context.view_layer.update()
    co=[o.matrix_world@V(c) for o in final for c in o.bound_box]
    print('CAR',kind,'tri',tri,'mats',len(mats),'size',[round(max(c[i] for c in co)-min(c[i] for c in co),2) for i in range(3)],'low',round(min(c.z for c in co),3))
    bpy.ops.object.select_all(action='DESELECT')
    for o in final: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(root/('shop3d/models/car_%s.glb'%kind)),export_format='GLB',use_selection=True,export_apply=True,export_vertex_color='NONE')
    if 'render' in sys.argv: render(kind)

def render(kind):
    scene.render.engine='CYCLES'; scene.cycles.samples=12; scene.cycles.use_denoising=True
    scene.render.resolution_x,scene.render.resolution_y=640,460; scene.view_settings.view_transform='Standard'
    w=scene.world=bpy.data.worlds.new('w'); w.use_nodes=True; b=next(n for n in w.node_tree.nodes if n.type=='BACKGROUND').inputs; b[0].default_value=(.75,.82,.95,1); b[1].default_value=.75
    sun=bpy.data.objects.new('s',bpy.data.lights.new('s','SUN')); sun.data.energy=2.6; sun.data.angle=.1; sun.rotation_euler=(radians(42),radians(-18),radians(-35)); scene.collection.objects.link(sun)
    bpy.ops.mesh.primitive_plane_add(size=80); g=bpy.data.materials.new('g'); g.use_nodes=True; next(n for n in g.node_tree.nodes if n.type=='BSDF_PRINCIPLED').inputs[0].default_value=(.42,.44,.46,1); bpy.context.object.data.materials.append(g)
    cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); scene.collection.objects.link(cam); scene.camera=cam; cam.data.lens=60
    for name,at in (('front',(-14,-11,8)),('back',(14,-11,8))):
        cam.location=at; cam.rotation_euler=(V((0,0,1.6))-V(at)).to_track_quat('-Z','Y').to_euler()
        scene.render.filepath=str(root/('.godot/gcar_%s_%s.png'%(kind,name))); bpy.ops.render.render(write_still=True)

if __name__=='__main__' and not globals().get('LIBRARY'):
    want=[a for a in sys.argv[sys.argv.index('--')+1:] if a in CARS] if '--' in sys.argv else []
    for kind in want or CARS: build(kind)
