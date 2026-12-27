"""blender -b -t 4 -P tools/build_dept_v2.py (add -- render for five views)."""
import bpy as b, random, sys, json, struct
from pathlib import Path
from math import pi,sin,cos
from mathutils import Vector
root=Path(__file__).resolve().parents[1]
out=root/'shop3d/models/store'
tmp=root/'.godot'
b.ops.wm.read_factory_settings(use_empty=True)
scene=b.context.scene
rng=random.Random(14)
L,R,F,B,H=-10.8,23.143,10.8,-35.486,6.81
C=(L+R)/2
S,D,G,T,V,W,I,P,A='돌벽 진한돌 금색 창틀 유리 불빛창 실내벽 바닥 초록'.split()
colors=dict(zip([S,D,G,T,V,W,I,P,A],'c29e86 795443 efb655 583e31 a0ced7 ffc977 fff5e2 e9deca 739443'.split()))
def rgb(h):
    return tuple((k/255)**2.2 for k in bytes.fromhex(h))+(1,)
def texture(name,size,sample):
    im=b.data.images.new(name,size,size,alpha=False)
    im.colorspace_settings.name='sRGB'
    im.pixels[:]=[v for j in range(size) for i in range(size) for v in sample(i,j)]
    im.pack()
    return im

def srgb(x):
    return 12.92*x if x<=.0031308 else 1.055*x**(1/2.4)-.055

def swatch(h):
    return tuple(srgb(v) for v in rgb(h)[:3])+(1,)

def granite(i,j):
    x,y=i%64,j%64
    c=.59 if x==0 or y==0 else 1 if x==1 or y==1 else .88+.041*sin(i//64*7+j//64*4)+rng.uniform(-.073,.073)
    return tuple(srgb(v*c**2.2) for v in rgb(colors[S])[:3])+(1,)

# Two tiles per axis. Integrate the 0.016-wide joint over boundary texels.
pitch=10.8/7
def tile(i,j):
    a=swatch('f1e5ce' if (i//128+j//128)%2==0 else 'f8f1e2')
    coverage=(1-.008*128/pitch)**sum(t%128 in (0,127) for t in (i,j))
    return tuple(x*coverage+y*(1-coverage) for x,y in zip(a,swatch('c1b8ac')))

palette=list(dict.fromkeys(list(colors.values())+(
    '543b30 ffd48a 68452e dbbda0 87614e e0ba8d 795344 81533e 926850 d9b699 edd0a8 '
    'a37c63 533727 ffe7a9 d8ad72 ce9961 ffde9e 694934 61412f 725036 765039 '
    '65793b 759045 506c36 889f50 78513e 84593f ffdc9a 906750 ad7634 e8b553 a4dfdd 80c3d7').split()))
palette+=['ffffff']*(64-len(palette))
sheet=texture('Palette',256,lambda i,j:swatch(palette[i//32+j//32*8]))
textures={S:texture('Granite',256,granite),P:texture('Tiles',256,tile)}
mats={}
def material(k):
    if k in mats:return mats[k]
    m=mats[k]=b.data.materials.new(k)
    m.use_nodes=True
    tree=m.node_tree
    p=tree.nodes.get('Principled BSDF')
    p.inputs['Roughness'].default_value=.32 if k in (G,V) else .68
    p.inputs['Metallic'].default_value=.42 if k==G else .14 if k==V else 0
    m.use_backface_culling=k!=V
    if not k.startswith('광고_'):
        n=tree.nodes.new('ShaderNodeTexImage')
        n.image=textures.get(k,sheet)
        tree.links.new(n.outputs[0],p.inputs[0])
    if k.startswith('광고_'):p.inputs[0].default_value=rgb('fff0ce')
    if k==V:p.inputs['Alpha'].default_value=.39
    if k==W:
        p.inputs['Emission Color'].default_value=(.28,.115,.025,1)
        p.inputs['Emission Strength'].default_value=1
    return m
def empty(name,z=0):
    o=b.data.objects.new(name,None)
    scene.collection.objects.link(o)
    o.location.y=-z
    return o
def start(name):
    global offset
    offset=0
    global verts,faces,attrs,label
    label=name
    verts=[];faces=[];attrs=[]
def poly(k,points,shade=None,uv=None):
    if offset:points=[(x+offset,y,z) for x,y,z in points]
    if k==S and shade:k=D
    if k==P:
        uv=[((x-L)/(2*pitch),(F-z)/(2*pitch)) for x,y,z in points]
    elif k!=S and uv is None:
        idx=palette.index((shade or colors[k]).lower())
        uv=[((idx%8+.5)/8,(idx//8+.5)/8)]*len(points)
    if uv is None:
        axis=0 if abs(points[0][0]-points[1][0])>abs(points[0][2]-points[1][2]) else 2
        uv=[(v[0]/6.4,v[2]/5.448) for v in points] if all(v[1]==points[0][1] for v in points) else [(v[axis]/6.4,v[1]/5.448) for v in points]
    faces.append(tuple(range(len(verts),len(verts)+len(points))))
    verts.extend((x,-z,y) for x,y,z in points)
    attrs.append((k,uv))
def finish(parent):
    mesh=b.data.meshes.new(label)
    mesh.from_pydata(verts,[],faces)
    keys=list(dict.fromkeys(a[0] for a in attrs))
    for k in keys:mesh.materials.append(material(k))
    uv=mesh.uv_layers.new()
    for f,(k,u) in zip(mesh.polygons,attrs):
        f.material_index=keys.index(k)
        for l,t in zip(f.loop_indices,u):
            uv.data[l].uv=t
    o=b.data.objects.new(label,mesh)
    scene.collection.objects.link(o)
    o.parent=parent
    o.location.y=-parent.location.y
    return o
# Local horizontal coordinate increases to the viewer's right on each elevation.
def pos(side,u,y,d):
    return ((u,y,F+d),(R+d,y,-u),(-u,y,B-d),(L-d,y,u))[side]
def box(k,a,c,y,h,d,e,side=0,tint=None,skip=()):
    v=[pos(side,u,j,w) for w in (d,e) for j in (y,h) for u in (a,c)]
    for i,ids in enumerate(((4,5,7,6),(1,0,2,3),(0,4,6,2),(5,1,3,7),(2,6,7,3),(0,1,5,4))):
        if i not in skip:poly(k,[v[q] for q in ids],tint)
def block(k,a,c,y,h,z,w,tint=None):
    box(k,a,c,y,h,z-F,w-F,0,tint)
def arc(k,r,s,y,h,depth,high,n,angle=pi/2,tint=None):
    # Elliptic courses, also used for the sloping glazed entrance canopy
    def pt(i,t,j):
        a=angle*(2*i/n-1)
        return (r*sin(a)*t,j,F+depth+s*cos(a)*t)
    for i in range(n):
        v=[pt(i+q,t,j) for t,j in ((1,y),(high,h)) for q in (0,1)]
        poly(k,[v[q] for q in (0,1,3,2)],tint)
        if k!=V and high==1:
            # Return the trim to the glass, including the inner face of the railing.
            inner=.93
            w=[pt(i+q,inner,j) for j in (y,h) for q in (0,1)]
            poly(k,[w[1],w[0],w[2],w[3]],tint)
            poly(k,[w[0],w[1],v[1],v[0]],tint)
            poly(k,[v[2],v[3],w[3],w[2]],tint)
            if i==0:poly(k,[w[0],v[0],v[2],w[2]],tint)
            if i==n-1:poly(k,[v[1],w[1],w[3],v[3]],tint)

def door_mesh(parent):
    import bmesh
    name='회전문'
    obj=next(o for o in old if o.name==name)
    bm=bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.00001)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(obj.data)
    bm.free()
    start(name)
    for f in obj.data.polygons:
        c=obj.material_slots[f.material_index].name[:6]
        k=V if c in ('A4DFDD','80C3D7') else G
        poly(k,[(v.x,v.z,-v.y) for v in [obj.data.vertices[i].co for i in f.vertices]],c)
    obj.name='source'+name
    finish(parent).location.y=0
b.ops.import_scene.gltf(filepath=str(tmp/'before_dept/백화점_바닥층.glb'))
old=list(scene.objects)
for o in old:
    if o.name=='바닥층':o.name='source'
towers=[L+2.355,R-2.355]
def window(side,u,w,d,ground):
    lo,hi=(.49,5.31) if ground else (1.51,5.15)
    a,c=u-w/2,u+w/2
    def piece(x,z,y,h,p,q,color,k=I):
        box(k,x,z,y,h,d+p,d+q,side,color)
    piece(a-.12,c+.12,lo-.1,hi+.1,-.03,.085,'543b30')
    piece(a,c,lo,hi,.08,.108,'ffd48a',W)
    for x in ([u-w/4,u,u+w/4] if ground else [u]):
        piece(x-.052,x+.052,hi-.91 if ground else lo,hi,.107,.17,'68452e')
    piece(a,c,hi-1,hi-.86,.104,.177,'68452e')
    for y in (lo-.23,hi+.1):
        piece(a-.31,c+.31,y,y+.16,-.012,.267,'dbbda0')
        piece(a-.24,c+.24,y-.075,y,-.018,.19,'87614e')
    for x in (a-.16,c+.16):
        piece(x-.048,x+.048,lo-.07,hi+.085,.01,.155,'e0ba8d')
def elevation(side,a,c,d,count,ground):
    # The rear and left have solid pale cut faces, plus a flat cap at story height.
    def part(k,y,h,p,q,t=None,skip=()):
        box(k,a,c,y,h,p,q,side,t,skip)
    part(I,0,H,0,d-.075,skip=(5,))
    part(S,0,H,d-.075,d,skip=(1,5))
    if side in (2,3):
        part(I,H-.12,H,d,d+(.32 if ground else .23),skip=(1,))

    if ground:
        part(I,.003,.43,d-.02,d+.11,'795344')
        part(I,5.72,6.66,d-.02,d+.135,'81533e')
        for y in [5.66,6.51]:part(G,y,y+.14,d+.1,d+.31)
    else:
        part(I,6.18,6.31,d-.012,d+.135,'926850')
        part(I,6.31,6.57,d-.02,d+.22,'d9b699')
        part(I,6.58,6.68,d-.02,d+.125,'edd0a8')
    if d>.7:
        for u in (a+.2,c-.2):
            box(I,u-.092,u+.092,.45 if ground else 0,5.66 if ground else 6.18,d-.014,d+.071,side,'a37c63')
        if ground:
            for u in (a+.49,c-.49):
                box(I,u-.21,u+.21,2.86,4.12,d+.018,d+.175,side,'533727')
                box(W,u-.14,u+.14,3.07,3.91,d+.16,d+.294,side,'ffe7a9')
                for y in [2.98,3.91]:
                    box(G,u-.2,u+.2,y,y+.095,d+.153,d+.337,side)
    for i in range(count):
        pitch=(c-a)/count
        window(side,a+pitch*(i+.5),pitch*.72 if ground else min(1.85,pitch*.45),d,ground)
def atrium(ground):
    global offset
    offset=C
    low=4.81 if ground else 0
    box(W,-4.4,4.4,low,H,0,.24)
    if ground:
        for a,c in [(-4.4,-1.72),(1.72,4.4)]:
            box(W,a,c,0,low,0,.2)
            box(V,a,c,.12,low,.21,.27)
            for x in (a+.07,(a+c)/2,c-.07):
                box(G,x-.07,x+.07,0,low,.27,.38)
            for y in (.01,3.61):box(G,a,c,y,y+.13,.27,.39)
        box(W,-1.72,1.72,4.44,low,0,.36)
    else:
        for x in [-3.35,-1.7,1.7,3.35]:
            box(I,x-.095,x+.095,0,H,.25,.58,0,'d8ad72',(4,5))
        for y in [.17,4.89]:
            box(I,-4.12,4.12,y,y+.18,.26,1.31,0,'ce9961')
        for i in range(24):
            def ledge(j):
                q=pi*(j/24-.5)
                return (4.39*sin(q),H-.65,F+.6+3.05*cos(q))
            poly(I,[(0,H-.65,F+.3),ledge(i),ledge(i+1)],'ffde9e')
    arc(V,4.4,3.06,low,H,.6,1,24)
    for i in range(13):
        a=pi*(i/12-.5)
        x,z=4.4*sin(a),.6+3.06*cos(a)
        box(I,x-.068,x+.068,low,H,z-.09,z+.09,0,'694934',(4,5))
    for y,h,k,t in [(H-.87,H-.19,I,'61412f'),(H-.19,H,G,None),(H-1.63,H-1.51,I,'725036')]:
        arc(I if k==G and not ground else k,4.5,3.17,y,h,.6,1,24,tint='efb655' if k==G else t)
    if not ground:arc(I,4.49,3.15,1.16,1.28,.6,1,24,tint='765039')
    offset=0

def floor(ground):
    global offset
    p=empty('바닥층' if ground else '중간층',F if ground else 0)
    start('실내바닥')
    block(P,L,R,-.24,0,B,F)
    finish(p)
    start('앞오른벽')
    depth=.75 if ground else .995
    for a,c,d in [(L-.99,L+5.7,depth),(L+5.7,C-4.4,.61),
                  (C+4.4,R-5.7,.61),(R-5.7,R+.99,depth)]:
        elevation(0,a,c,d,1,ground)
    atrium(ground)
    for group in [0,1]:
        if group:start('왼뒤벽')
        side=3 if group else 1
        for a,c,d,n in [(B,F-7,.61,8),(F-7,F,.99,1)]:
            elevation(side,a if group else -c,c if group else -a,d,n,ground)
        if group:elevation(2,-R-.61,-L+.61,.61,7,ground)
        finish(p)
    if ground:
        door_mesh(p)
        start('둥근유리지붕')
        offset=C
        # Gold drum above the rotating leaf and a recessed luminous soffit.
        def rim(i,y,r=1):
            a=pi*(i/32-.5)
            return (5.73*r*sin(a),y,F+.6+5.055*r*cos(a))
        for i in range(32):
            poly(G,[rim(i,4.81),rim(i,4.81,.94),rim(i+1,4.81,.94),rim(i+1,4.81)])
            poly(W,[(0,4.81,F+.6),rim(i+1,4.81,.94),rim(i,4.81,.94)])
            a,q=i*pi/16,(i+1)*pi/16
            def drum(t,y):return (2.41*sin(t),y,F+2.54+2.41*cos(t))
            poly(G,[drum(a,4.62),drum(q,4.62),drum(q,4.81),drum(a,4.81)])
            poly(G,[(0,4.62,F+2.54),drum(q,4.62),drum(a,4.62)])
        box(G,-5.73,5.73,4.81,5.05,.4,.6)
        for i in range(4):
            arc(V,5.7*cos(i*.205),5.04*cos(i*.205),5.01+1.42*sin(i*.205),5.01+1.42*sin((i+1)*.205),.6,cos((i+1)*.205)/cos(i*.205),32)
        for i in range(13):
            a=pi*(i/12-.5)
            for j in range(4):
                def rib(t,q):return (5.73*cos(t)*sin(q),5.04+1.42*sin(t),F+.6+5.05*cos(t)*cos(q))
                poly(G,[rib(j*.205,a-.009),rib(j*.205,a+.009),rib((j+1)*.205,a+.009),rib((j+1)*.205,a-.009)])
        arc(G,5.73,5.055,4.81,5.06,.6,1,32)
        finish(p)
        offset=0
    return p

def sign(side,u,d):
    curve=b.data.curves.new('sign','FONT')
    curve.font=b.data.fonts.load('C:/Windows/Fonts/malgunbd.ttf')
    curve.body='구멍백화점'
    curve.align_x='CENTER'
    curve.align_y='CENTER'
    curve.resolution_u=3
    curve.extrude=.047
    obj=b.data.objects.new('text',curve)
    scene.collection.objects.link(obj)
    b.context.view_layer.update()
    scale=5.98/obj.dimensions.x
    mesh=b.data.meshes.new_from_object(obj.evaluated_get(b.context.evaluated_depsgraph_get()))
    for f in mesh.polygons:
        poly(G,[pos(side,u+x*scale,2.98+y*scale*1.23,d+.07+z) for x,y,z in (mesh.vertices[i].co for i in f.vertices)])
    b.data.objects.remove(obj,do_unlink=True)
def shrub(x,z,r,h):
    for i in range(8):
        def v(j,t):
            q=pi*t/5
            return (x+r*cos(j*pi/4)*sin(q),1.11+h*(1-cos(q))/2,z+r*sin(j*pi/4)*sin(q))
        for t in range(5):
            pts=[v(i,t),v(i,t+1),v(i+1,t+1),v(i+1,t)]
            poly(A,list(dict.fromkeys(pts)) if t!=4 else pts[:2]+pts[3:],rng.choice(['65793b','759045','506c36','889f50']))
def roof():
    global offset
    p=empty('꼭대기')
    start('탑')
    for x in towers:
        z=F-2.68
        def cap(k,r,y,h,t=None):block(k,x-r,x+r,y,h,z-r,z+r,t)
        box(S,x-3.68,x+3.68,0,4.95,z-3.68-F,z+3.68-F,skip=(5,))
        cap(S,3.56,4.95,7.78,'78513e')
        for y,r,h,k in [(1.03,3.86,.19,G),(4.56,3.81,.19,S),(4.75,3.94,.28,S),(7.54,3.79,.21,G),(7.75,3.96,.44,S),(8.19,3.52,.16,S)]:cap(k,r,y,y+h)
        for s,(u,d) in enumerate([(x,z-F),( -z,x-R),(-x,B-z),(z,L-x)]):
            for i in range(4):
                a=u-3.14+i*1.65
                box(W,a,a+1.33,5.22,7.36,d+3.54,d+3.59,s)
            for i in range(5):
                a=u-3.31+i*1.655
                box(S,a-.16,a+.16,5,7.59,d+3.53,d+3.74,s)
            box(S,u-3.52,u+3.52,8.33,8.83,d+3.22,d+3.53,s)
    sign(0,towers[1],1)
    sign(1,-F+2.68,towers[1]+3.68-R)
    finish(p)
    start('난간')
    block(S,L,R,-.12,.03,B,F)
    offset=C
    block(S,-4.54,4.54,.03,1.55,F-.85,F+.68)
    offset=0
    for side,a,c in [(0,L+6,C-4.58),(0,C+4.58,R-6),(1,-F+6,-B),(2,-R,-L),(3,B,F-6)]:
        for y,h,e,k in [(0,1.05,.77,D),(1.05,1.24,1,G),(1.24,1.56,.84,S),(2.64,2.9,.84,S)]:
            box(S if k==D else k,a-.34,c+.34,y,h,-.31,e,side,'84593f' if k==D else None)
        n=max(1,round((c-a)/.62))
        for i in range(n+1):
            u=a+i*(c-a)/n
            r=.24 if i%9==0 else .09
            box(S,u-r,u+r,1.55,2.68,.31-r,.49+r,side)
    offset=C
    for y,h,k in [(0,1.07,D),(1.07,1.27,G),(1.27,1.56,S),(2.64,2.91,S)]:
        arc(S if k==D else k,4.53,3.21,y,h,.6,1,24,tint='84593f' if k==D else None)
    for i in range(24):
        def deck(j,y):
            q=pi*(j/24-.5)
            return (4.53*sin(q),y,F+.6+3.21*cos(q))
        poly(S,[(0,1.56,F-.02),deck(i,1.56),deck(i+1,1.56)])
    for i in range(21):
        a=pi*(i/20-.5)
        x,d=4.5*sin(a),.6+3.18*cos(a)
        box(S,x-.09,x+.09,1.55,2.66,d-.12,d+.12)
    finish(p)
    start('유리천장')
    offset=C
    block(T,-4.72,4.72,.03,.65,B+6,F-.94,'ffdc9a')
    for x in (-4.8,4.8):
        block(V,x-.025,x+.025,.65,4.55,B+6,F-.9)
    for j in range(10):
        z=B+6+j*(F-.9-B-6)/9
        for x in (-4.8,4.8):block(T,x-.09,x+.09,.03,4.56,z-.08,z+.08)
        for i in range(16):
            def pt(q,z,r=1):return (-4.8*cos(q*pi/16)*r,4.55+2.45*sin(q*pi/16)*r,z)
            if j==0:
                poly(V,[pt(i,z),pt(i+1,z),pt(i+1,F-.9),pt(i,F-.9)][::-1])
                if i%2==0:
                    poly(T,[pt(i-.045,z,1.01),pt(i+.045,z,1.01),pt(i+.045,F-.9,1.01),pt(i-.045,F-.9,1.01)][::-1])
            poly(T,[pt(i,z-.085,1.016),pt(i+1,z-.085,1.016),pt(i+1,z+.085,1.016),pt(i,z+.085,1.016)][::-1])
            if j in (0,9):
                poly(V,[(0,4.55,z),pt(i+1,z),pt(i,z)][::1 if j==9 else -1])
                poly(T,[pt(i,z,1.03),pt(i+1,z,1.03),pt(i+1,z,.965),pt(i,z,.965)][::1 if j==9 else -1])
        if j in (0,9):
            poly(V,[(-4.8,.65,z),(4.8,.65,z),(4.8,4.55,z),(-4.8,4.55,z)][::1 if j==9 else -1])
            block(T,-4.88,4.88,4.44,4.65,z-.09,z+.09)
            for i in range(1,6):
                x=1.6*i-4.8
                block(T,x-.064,x+.064,.6,4.55+2.45*(1-(x/4.8)**2)**.5,z-.07,z+.07)
    finish(p)
    start('정원')
    for x in [L+2,C-7.6,C+7.6,R-2]:
        for z in [-28,-17,-6]:
            block(A,x-1.24,x+1.24,.03,1.24,z-4.55,z+4.55,'906750')
            for i in range(6):shrub(x,z-3.75+i*1.5,1.16,4.7 if i==2 else rng.uniform(1.5,2.4))
    for x in [C-8,C+8]:
        block(A,x-3.8,x+3.8,.03,1.21,B+1,B+3.6,'906750')
        for j in range(5):shrub(x-3+j*1.5,B+2.3,1.2,2.3)
    finish(p)
    return p
def ads():
    p=empty('광고')
    start('양쪽광고')
    for x,side in zip(towers,['왼쪽','오른쪽']):
        a,c=x-2.53,x+2.53
        y,h=H,4*H
        box(G,a,c,y,h,1.27,1.32)
        for u in (a,c-.16):box(G,u,u+.16,y,h,1.31,1.37)
        for v in (y,h-.16):box(G,a+.16,c-.16,v,v+.16,1.31,1.37)
        k='광고_'+side
        colors[k]='ffffff'
        poly(k,[(u,v,F+1.33) for u,v in [(a+.15,y+.15),(c-.15,y+.15),(c-.15,h-.15),(a+.15,h-.15)]],uv=[(0,0),(1,0),(1,1),(0,1)])
    finish(p)
    return p
def save(name,objects):
    b.ops.object.select_all(action='DESELECT')
    for obj in objects:obj.select_set(True)
    path=out/('백화점_'+name+'.glb')
    b.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_vertex_color='NONE',export_texcoords=True,export_all_vertex_colors=False,export_materials='EXPORT',export_image_format='AUTO')
    data=path.read_bytes()
    doc=json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
    parts=[q for node in doc['nodes'] if 'mesh' in node for q in doc['meshes'][node['mesh']]['primitives']]
    print('COUNT',name,sum(doc['accessors'][q['indices']]['count'] for q in parts)//3,len(parts),flush=True)
    assert all('COLOR_0' not in q['attributes'] and 'TEXCOORD_0' in q['attributes'] for q in parts)
    assert all(m.get('doubleSided',False)==(m['name']==V) for m in doc['materials'])
    if name=='바닥층':
        # Test conservative per-face bounds in assembled building coordinates.
        b.context.view_layer.update()
        for o in objects:
            if o.type!='MESH' or o.name=='회전문':continue
            for f in o.data.polygons:
                pts=[o.matrix_world @ o.data.vertices[i].co for i in f.vertices]
                x,z,y=zip(*pts)
                if min(y)<4.6:assert -min(z)<=11.90001,(o.name,pts)
                if min(y)<3.2 and max(y)>0 and -min(z)>5 and -max(z)<20:
                    assert max(x)<=C-1.55 or min(x)>=C+1.55,(o.name,pts)
        door=next(n for n in doc['nodes'] if n['name']=='회전문')
        assert door.get('translation',[0,0,0])==[0,0,0]
        bounds=[doc['accessors'][q['attributes']['POSITION']] for q in doc['meshes'][door['mesh']]['primitives']]
        assert abs(min(a['min'][2] for a in bounds)-.2)<1e-5
        assert abs(max(a['max'][2] for a in bounds)-4.88)<1e-5
    return sum(doc['accessors'][q['indices']]['count'] for q in parts)//3,len(parts)
def generate():
    ground=floor(True)
    middle=floor(False)
    top=roof()
    ad=ads()
    for o in old:b.data.objects.remove(o,do_unlink=True)
    total=surfaces=0
    for obj,name in [(ground,'바닥층'),(middle,'중간층'),(top,'꼭대기'),(ad,'광고')]:
        obj.name=name
        for child in obj.children:child.name=child.name.split('.')[0]
        triangles,n=save(name,[obj,*obj.children])
        if obj==ad:
            assert surfaces+n<=60
            continue
        repeat=4 if obj==middle else 1
        total+=triangles*repeat
        surfaces+=n*repeat
        for child in obj.children:child.name='done_'+child.name
    top.location.z=5*H
    middle.location.z=H
    next(o for o in ground.children if o.name.endswith('회전문')).location.x=C
    objects=[*ground.children,*top.children,*middle.children]
    template=list(middle.children)
    for i in range(2,5):
        for child in template:
            o=child.copy()
            scene.collection.objects.link(o)
            o.location.z=(i-1)*H
            objects.append(o)
    b.ops.object.select_all(action='DESELECT')
    for o in objects:o.select_set(True)
    b.context.view_layer.objects.active=objects[0]
    b.ops.object.join()
    joined=b.context.object
    joined.name='백화점'
    b.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
    assert save('5층_미리보기',[joined])[0]==total<=120000 and surfaces<=60
generate()

if 'render' in sys.argv:
    b.ops.wm.read_factory_settings(use_empty=True)
    scene=b.context.scene
    b.ops.import_scene.gltf(filepath=str(out/'백화점_5층_미리보기.glb'))
    scene.render.engine='CYCLES'
    scene.cycles.samples=8
    scene.cycles.use_denoising=True
    scene.world=b.data.worlds.new('sky')
    scene.world.color=(1.07,1.1,1.18)
    b.ops.mesh.primitive_plane_add(size=600,location=(0,0,-.45))
    b.ops.object.light_add(type='SUN')
    sun=b.context.object
    sun.data.energy=2.65
    sun.data.angle=.12
    sun.data.color=(1,.86,.7)
    b.ops.object.camera_add()
    cam=scene.camera=b.context.object
    cam.data.type='ORTHO'
    cam.data.ortho_scale=73
    cam.data.clip_end=500
    scene.render.resolution_x=scene.render.resolution_y=960
    def load(key):
        b.ops.import_scene.gltf(filepath=str(out/('백화점_'+key+'.glb')))
        return list(b.context.selected_objects)
    for name,s in [('front',1),('back',-1),('front_ad',1),('in1',1),('in2',1)]:
        target=Vector((6,12,19))
        if name=='front_ad':load('광고')
        if name.startswith('in'):
            for o in scene.objects:
                if o.type=='MESH':o.hide_render=True
            for o in load('바닥층' if name=='in1' else '중간층'):
                o.hide_render=o.name.split('.')[0] not in ('왼뒤벽','실내바닥')
            target=Vector((C,12,2))
            cam.data.ortho_scale=58
        cam.location=target+Vector((66*s,-115*s,112 if name.startswith("in") else 52))
        cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
        sun.rotation_euler=Vector((.43*s,.79*s,-1)).to_track_quat('-Z','Y').to_euler()
        scene.render.filepath=str(tmp/('dept_v2_'+name+'.png'))
        b.ops.render.render(write_still=True)


