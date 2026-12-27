"""Blender background build. Pass -- refs or -- sheet to render."""
import bpy as b, bmesh, sys
from math import *
from mathutils import Vector as V, Euler
from pathlib import Path
root=Path(__file__).resolve().parents[1]
b.ops.wm.read_factory_settings(use_empty=True)
scene=b.context.scene
mats={}
groups={}
body='Body'
g=body
def mesh(v,f,c):
    vs,fs,cs=groups.setdefault(g,([],[],[]))
    n=len(vs)
    vs.extend(v)
    fs.extend([i+n for i in face] for face in f)
    cs.extend(c if isinstance(c,list) else [c]*len(f))

def loft(rows,c,closed=False,caps=True):
    n=len(rows[0])
    f=[]
    for j in range(len(rows)-1+int(closed)):
        a=j*n
        d=(j+1)%len(rows)*n
        for i in range(n):
            k=(i+1)%n
            f.append([a+i,a+k,d+k,d+i])
    if caps and not closed:
        f.extend([list(reversed(range(n))),list(range(n*(len(rows)-1),n*len(rows)))])
    mesh(sum(rows,[]),f,c)

def sp(x,p):
    return copysign(abs(x)**p,x)
def ring(n=32,p=1):
    return [(sp(cos(t*tau/n),p),sp(sin(t*tau/n),p)) for t in range(n)]
def oval(o,r,c,rot=(0,0,0),p=1,n=24):
    a=Euler(rot).to_matrix()
    rows=[]
    for j in range(n//2+1):
        t=(j*2/n-.5)*(pi-.003)
        h=sp(sin(t),p)
        w=sp(cos(t),p)
        rows.append([V(o)+a@V((x*w*r[0],y*w*r[1],h*r[2])) for x,y in ring(n,p)])
    loft(rows,c)
def smooth(seq,k=4):
    result=[]
    for i in range(len(seq)-1):
        a,l,r,d=[V(seq[max(0,min(j,len(seq)-1))]) for j in range(i-1,i+3)]
        for j in range(k):
            t=j/k
            result.append(l+.5*t*((r-a)+t*((2*a-5*l+4*r-d)+t*(3*(l-r)+d-a))))
    return result+[V(seq[-1])]
def tube(path,r,c,n=12,axis=None):
    points=list(map(V,path))
    rows=[]
    for i,o in enumerate(points):
        w=(points[min(i+1,len(path)-1)]-points[max(0,i-1)]).normalized()
        if axis is None: axis=w.orthogonal()
        u=w.cross(V(axis)).normalized()
        axis=u.cross(w)
        rr=r[i] if isinstance(r,list) else r
        rx,ry=rr if isinstance(rr,tuple) else (rr,rr)
        rows.append([o+axis*(x*rx)+u*(y*ry) for x,y in ring(n)])
    loft(rows,c)
def disk(o,axis,r,h,c,n=32):
    a=V(axis).normalized()*h/2
    tube([V(o)+a*t for t in (-1,-.82,.82,1)],[r*.95,r,r,r*.95],c,n)
def zform(seq,c,p=1,n=36,k=3):
    loft([[(x*a,y*b+dy,z) for x,y in ring(n,p)] for z,a,b,dy in smooth(seq,k)],c)
def patch(points,c,th=.017):
    # Rolled edges around a tailored panel
    mid=sum(map(V,points),V())/len(points)
    loft([[mid+(V(pt)-mid)*k+V((0,dy,0)) for pt in points] for k,dy in [(.96,th),(1,0),(.97,-th*.55),(.9,-th*.72)]],c)

from mathutils import Matrix as M
models=root/'shop3d/models'
names=['manager_'+n for n in ('peacock','flamingo','gazelle')]
def sheet(ref=False):
    b.ops.wm.read_factory_settings(use_empty=True)
    sc=b.context.scene
    sc.render.engine='CYCLES'
    sc.cycles.samples=6
    sc.cycles.use_denoising=True
    sc.view_settings.view_transform='AgX'
    sc.view_settings.look='AgX - Medium High Contrast'
    sc.world=b.data.worlds.new('Studio')
    sc.world.color=(.52,.58,.69)
    def place(data,pos):
        ob=b.data.objects.new(data.name,data)
        sc.collection.objects.link(ob)
        ob.location=pos
        return ob
    cam=place(b.data.cameras.new('Studio'),(0,-30,1.86))
    cam.rotation_euler.x=pi/2
    cam.data.type='ORTHO'
    sc.camera=cam
    for pos,power,size in [((-4,-5,8),960,6),((6,-6,4),540,6),((1,4,7),1150,7)]:
        l=b.data.lights.new('Light','AREA')
        l.energy=power
        l.size=size
        ob=place(l,pos)
        ob.rotation_euler=(-V(pos)).to_track_quat('-Z','Y').to_euler()
    lineup=['merchant_eagle']+(['secretary_owl','giraffe'] if ref else names)+['deer']
    objects=[]
    for i,name in enumerate(lineup):
        b.ops.object.select_all(action='DESELECT')
        b.ops.import_scene.gltf(filepath=str(models/(name+'.glb')))
        for ob in b.context.selected_objects:
            objects.append((i,ob,ob.matrix_world.copy()))
    for view,yaw,pitch in [('front',0,0)] if ref else [('front',0,0),('side',90,0),('game',-37,29)]:
        spacing=2.82 if yaw==90 else 2.77
        cam.data.ortho_scale=spacing*len(lineup)+.56
        cam.location.z=1.73 if pitch else 1.94
        for i,ob,T in objects:
            x=(i-(len(lineup)-1)/2)*spacing
            if i==1 and not ref and yaw: x+=.38 if yaw>0 else -.18
            ob.matrix_world=M.Translation((x,0,0))@M.Rotation(radians(pitch),4,'X')@M.Rotation(radians(yaw),4,'Z')@T
        sc.render.resolution_x=int(cam.data.ortho_scale*130)
        sc.render.resolution_y=584
        sc.render.filepath=str(root/'.godot'/('managers_'+view+'.png'))
        b.ops.render.render(write_still=True)
if 'refs' in sys.argv:
    sheet(True)
    sys.exit(0)

coat,trim,bag,mark='재킷','재킷테','가방','무늬'
white,ink,rose,cocoa,tan,pearl,pink,light='Porcelain','Onyx','Rose','Espresso','Honey','Pearl','Coral','Shell'
palette=dict(zip((coat,trim,bag,mark,white,ink,rose,cocoa,tan,pearl,pink,light),
    'ffe6b8 f5b643 9d512d ffc653 fffefa 201523 eb7877 512c26 cf8647 ece6ff ff879d ffc3bd'.split()))
def mat(c):
    if c not in mats:
        m=b.data.materials.new(c)
        m.use_nodes=True
        p=m.node_tree.nodes['Principled BSDF'].inputs
        m.diffuse_color=[((int(palette[c][i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4)]+[1]
        p['Base Color'].default_value=m.diffuse_color
        p['Roughness'].default_value=.26 if c in (ink,pearl,trim,mark) else .52
        p['Metallic'].default_value=.52 if c in (trim,mark) else .13 if c==pearl else 0
        mats[c]=m
    return mats[c]

def save(name,piv):
    total=0
    obs=[]
    for key,(vs,fs,cs) in groups.items():
        origin=V(piv.get(key,(0,0,0)))
        me=b.data.meshes.new(key)
        if key in ('Left','Right'):
            floor=min(v[2] for v in vs)
            vs=[(x,y,z-floor) for x,y,z in vs]
        me.from_pydata([V(v)-origin for v in vs],[],fs)
        colors=list(dict.fromkeys(cs))
        for col in colors: me.materials.append(mat(col))
        me.polygons.foreach_set('material_index',[colors.index(c) for c in cs])
        bm=bmesh.new()
        bm.from_mesh(me)
        assert all(e.is_manifold for e in bm.edges)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        for e in bm.edges: e.smooth=e.calc_face_angle(0)<1.05
        for f in bm.faces: f.smooth=True
        bm.to_mesh(me)
        bm.free()
        total+=len(me.loop_triangles)
        ob=b.data.objects.new(key,me)
        scene.collection.objects.link(ob)
        ob.location=origin
        ob.select_set(True)
        obs.append(ob)
    assert total<=25000 and len(set(c for _,_,cs in groups.values() for c in cs))<=12
    print('COUNT',name,total,flush=True)
    b.ops.export_scene.gltf(filepath=str(models/(name+'.glb')),export_format='GLB',use_selection=True)
    for ob in obs: b.data.objects.remove(ob,do_unlink=True)
    groups.clear()

def bead(o,r,c,n=10):
    oval(o,(r,r,r),c,n=n)

def handbag():
    x=.78
    oval((x,-.49,.465),(.308,.142,.206),bag,p=.28,n=20)
    oval((x,-.51,.556),(.302,.145,.126),cocoa,p=.33,n=16)
    oval((x,-.522,.57),(.301,.145,.121),bag,p=.33,n=16)
    oval((x,-.677,.463),(.058,.023,.068),trim,p=.33,n=12)
    disk((x,-.706,.47),(0,-1,0),.025,.012,mark,10)
    tube([(x+.205*cos(t*pi/16),-.49+.076*sin(t*pi/16),.66+.208*sin(t*pi/16)) for t in range(17)],.029,bag,8)
    for s in (-1,1):
        oval((x+s*.205,-.49,.67),(.049,.044,.038),trim,p=.44,n=10)

def outfit(piv,fur,gaz):
    global g
    oval((0,0,.525),(.485,.39,.23),coat if gaz else fur,n=20)
    zform([(.51,.52,.414,0),(.57,.558,.446,0),(.86,.51,.42,0),(1.12,.54,.41,0),(1.265,.42,.332,0),(1.32,.29,.26,0)],coat,.9,24,2)
    patch([(-.284,-.359,1.31),(.284,-.359,1.31),(0,-.463,.89)],white)
    for s in (-1,1):
        g='Body'
        pts=[(s*x,y,z) for x,y,z in [(.236,-.369,1.345),(.411,-.292,1.18),(.308,-.398,1.15),(.388,-.338,1.087),(.01,-.482,.815)]]
        patch(pts,coat)
        tube(pts,.018,trim,8)
        oval((s*.364,-.352,.686),(.108,.03,.033),trim,(0,s*-.12,s*.57),.41,n=12)
        g='Left' if s<0 else 'Right'
        x=s*(.269 if gaz else .31)
        piv[g]=(x,-.057,.173) if gaz else (x,-.105,.18)
        leg=tan if gaz else rose if fur==pink else light
        oval((x,0,.312),(.125,.132,.232),leg,p=.75,n=14)
        oval((x,0,.416),(.174,.19,.16),coat if gaz else fur,n=14)
        if gaz:
            oval((x,-.076,.12),(.174,.21,.12),cocoa,p=.76,n=16)
        else:
            oval((x,-.091,.092),(.172,.217,.092),leg,n=16)
            for j in (-1,0,1):
                oval((x+j*.114,-.241+.041*abs(j),.071),(.079,.147,.071),leg,(0,0,j*.32),n=12)
        g='ArmL' if s<0 else 'ArmR'
        piv[g]=(s*.611,-.099,.692) if gaz else (s*.66,0,.84)
        path=[(s*.422,0,1.119),(s*.55,-.025,1.067),(s*.664,-.102,.932),
              (s*.704,-.233,.833),(s*.686,-.372,.802)] if s>0 else [
              (-.422,0,1.119),(-.539,0,1.061),(-.629,-.017,.933),(-.711,-.067,.716)]
        tube(smooth(path,2),[.116,.16,.179,.179,.168,.16,.154,.15,.144][:2*len(path)-1],coat,14)
        end=V(path[-1])
        d=(end-V(path[-2])).normalized()
        tube([end+t*d for t in (-.043,.007)],.162,trim,18)
        if gaz:
            oval(end+d*.086,(.113,.125,.156),tan,(-1.32 if s>0 else -.25,.28*s,0),n=12)
            oval(end+d*.19,(.121,.142,.101),cocoa,(-1.32 if s>0 else -.25,.28*s,0),n=12)
        else:
            oval(end+d*.074,(.135,.13,.167),fur,(-1.32 if s>0 else -.25,.28*s,0),n=14)
            for j in (-1,0,1):
                oval(end+d*(.167-.029*abs(j))+V((j*.072,0,0)),(.063,.086,.117),fur,(-1.32 if s>0 else -.25,.26*j,0),n=10)
        if s>0: handbag()
    g='Body'
    for h in (.752,.605): disk((0,-.456,h),(0,-1,0),.05,.049,trim,16)
def necklace(profile):
    def strand(a):
        h=1.55-.163*max(0,cos(a))
        for lo,hi in zip(profile,profile[1:]):
            if lo.x<=h<=hi.x:
                _,w,front,back=lo.lerp(hi,(h-lo.x)/(hi.x-lo.x))
                return ((w+.026)*sin(a),(back-front)/2-((back+front)/2+.026)*cos(a),h)
    tube([strand(i*tau/22) for i in range(23)],.015,pearl,6)
    for i in range(-11,11):
        bead(strand(i*tau/22),.051 if i else .065,pearl,10)


def head_and_neck(fur):
    gaz=fur==tan
    bend=.085 if fur==pink else .045 if not gaz else .012
    center=2.32
    depth=.115 if gaz else .142
    def fit(pt):
        x,y,z=pt
        h=(z-2.485)/.691
        taper=1-.27*min(1,max(0,-h))**1.5 if gaz else 1
        return (.72*x*taper,.76*(y+.089)-depth,center+.78*(z-2.485))

    # Height, half width, forward and rear extents. Blend into the cheek
    # rings before reaching the eyes, keeping the nape continuous.
    profile=smooth([(1.21,.302,.31,.265),(1.34,.275,.302,.238),
                    (1.49,.238,.241,.225),(1.66,.204,.204-bend,.204+bend),
                    (1.76,.216,.243-bend,.21+bend),
                    (1.83,.259,.346-bend,.221+bend),
                    (1.91,.33 if gaz else .385,.453 if gaz else .46,.267 if gaz else .229+.85*bend),
                    (1.98,.408 if gaz else .48,.54 if gaz else .551,.312 if gaz else .26+.53*bend),
                    (2.04,.479 if gaz else .53,depth+.465,.465-depth)],2)
    necklace(profile)
    rows=[[(w*x,(back-front)/2+y*(back+front)/2,h) for x,y in ring(36)]
          for h,w,front,back in profile[:-1]]
    for j in range(-3,10):
        t=j*(pi-.003)/18
        w=sp(cos(t),.94)
        rows.append([fit((.84*w*x,.70*w*y-.089,2.485+.691*sp(sin(t),.94))) for x,y in ring(36,.94)])
    colors=[fur]*(36*(len(rows)-1)+2)
    if gaz:
        # Narrow the white throat into the muzzle, on the neck surface itself.
        for j,row in enumerate(rows[:-1]):
            h=row[0][2]
            width=3 if h<2.1 else 0
            mid=j*36+27
            colors[mid-width:mid+width]=[white]*(2*width)
    loft(rows,colors)
    print('Head',max(v[2] for v in rows[-1]))
    return fit

def face(gaz):
    # Local coordinates on the tangent plane of each cheek
    for s in (-1,1):
        def pos(x,d,h):
            return (s*(.388+.88*x+.475*(d-.035)),-.721+.475*x-.88*(d-.035),2.46+h)
        def spot(x,d,h,r,c,n=16,a=0):
            oval(pos(x,d,h),r,c,(0,-s*a,s*.495),n=n)
        if gaz:
            spot(-.024,-.022,.049,(.26,.088,.347),coat,20,.24)
            spot(-.073,.021,-.095,(.104,.057,.29),cocoa,16,.55)
        spot(.007,.027,.004,(.167,.064,.176),white,20,.19)
        spot(.004,.07,.014,(.142,.061,.155),ink,20)
        spot(.003,.112,-.027,(.105,.028,.1),cocoa,16)
        spot(.002,.132,.011,(.084,.019,.104),ink,16)
        bead(pos(-s*.045,.152,.063),.036,white)
        bead(pos(s*.039,.149,-.037),.016,white,8)
        tube([pos(x,d,h) for x,d,h in [(-.16,.067,.033),(-.117,.095,.104),(-.053,.097,.144),(.034,.091,.155),(.126,.071,.143),(.201,.046,.151),(.28,.011,.215)]],
             [.008,.021,.027,.033,.036,.022,.004],ink,10)
        for i in range(2):
            tube([pos(.111+i*.045,.077,.14),pos(.16+i*.047,.075,.18),pos(.176+i*.059,.061,.236-i*.012)],[.023,.016,.002],ink,8)
        lift=.038 if gaz else 0
        tube([pos(-.147,.02+lift,.257),pos(-.06,.002+lift,.285),pos(.012,-.014+lift,.284),pos(.105,-.043+lift,.258)],[.012,.023,.019,.003],cocoa,8)
        spot(.119,-.013,-.193,(.087,.036,.04),rose,12,.12)
        bead((s*.742,-.273,2.203),.058,trim)
        bead((s*.742,-.273,2.105),.075,pearl,12)

def antelope():
    oval((0,-.715,2.237),(.386,.225,.217),white,n=22)
    oval((0,-.93,2.315),(.13,.068,.073),cocoa,p=.75,n=16)
    tube([(0,-.947,2.29),(0,-.947,2.209)],.014,cocoa,8)
    for s in (-1,1):
        tube([(0,-.947,2.209),(.065*s,-.943,2.187),(.127*s,-.922,2.2),(.17*s,-.885,2.23)],[.014,.015,.012,.004],cocoa,8)
        for y,r,c in [(0,1,tan),(-.077,.73,cocoa),(-.112,.56,light)]:
            oval((.85*s,y,2.916),(.199*r,.118*r,.413*r),c,(0,s*.952,0),n=18)

def horns():
    for s in (-1,1):
        path=smooth([(s*x,y,z) for x,y,z in [(.297,-.08,3.003),(.339,-.072,3.28),(.461,.04,3.54),(.524,.181,3.726),(.504,.261,3.921)]],4)
        tube(path,[.105*(1-(i/16)**2)+.005 for i in range(17)],cocoa,14)
        for j in range(2,14,2):
            disk(path[j],path[j+1]-path[j-1],.114*(1-(j/16)**2)+.006,.043,ink,12)

def flamingo():
    path=[(0,-.72,2.421),(0,-.845,2.401),(0,-.961,2.338),(0,-1.023,2.266),(0,-1.05,2.206),
          (0,-1.06,2.131),(0,-1.056,2.051),(0,-1.03,1.98),(0,-1.012,1.961)]
    rows=[]
    for i,pt in enumerate(path):
        axis=(V(path[min(8,i+1)])-V(path[max(0,i-1)])).cross(V((1,0,0))).normalized()
        w=[.209,.214,.193,.171,.146,.119,.08,.035,.005][i]
        rows.append([V(pt)+axis*(y*w*.84)+V((x*w,0,0)) for x,y in ring(20)])
    loft(rows[:5],light)
    loft(rows[4:],ink)
    for s in (-1,1):
        tube([(s*x,y,h) for x,y,h in [(.19,-.755,2.368),(.202,-.832,2.338),(.176,-.929,2.281),(.133,-.973,2.203)]],[.008,.014,.013,.005],cocoa,8)

def peacock(piv):
    oval((0,-.821,2.308),(.164,.192,.063),tan,n=16)
    tube([(0,-.719,2.377),(0,-.835,2.384),(0,-.975,2.365),(0,-1.09,2.308)],
         [(.217,.125),(.191,.113),(.114,.072),(.009,.008)],trim,18,(1,0,0))
    for j in range(-3,4):
        a=j*.303
        t=V((sin(a),.31,cos(a)))
        o=V((0,.077,3.062))
        tube([o,o+t*.554],.021,pearl,7)
        oval(o+t*.581,(.096,.058,.137),white,(-.29,a,0),n=12)
        oval(o+t*.562+V((0,-.051,0)),(.046,.023,.061),mark,(-.29,a,0),n=10)
    global g
    for j in range(-4,5):
        g='Tail'+str(j+5)
        piv[g]=(0,.309,.79)
        a=j/4
        def spine(t):
            return V((a*.772*t,.309+(1.37-.67*a*a)*t,.79-(.66+.02*abs(j))*sin(t*pi*.5)+.029*t))
        def frame(t):
            d=(spine(t+.001)-spine(t-.001)).normalized()
            u=d.cross(V((0,0,1))).normalized()
            return u,u.cross(d)
        rows=[]
        for i in range(13):
            t=i/12
            u,v=frame(t)
            w=[.048,.082,.096,.112,.123,.137,.145,.151,.157,.16,.149,.112,.009][i]
            rows.append([spine(t)+w*(x*u+y*.46*v) for x,y in ring(10)])
        loft(rows,white)
        t=.814
        u,v=frame(t)
        d=v.cross(u)
        o=spine(t)+.064*v
        def eye(rx,ry,h,c):
            loft([[o+v*(h+z)+k*(u*rx*x+d*ry*y) for x,y in ring(14)] for k,z in [(1,-.021),(1,0),(.83,.01)]],c)
        eye(.106,.135,0,mark)
        eye(.068,.094,.008,white)
        eye(.043,.061,.015,mark)
    g='Body'

for idx,fur in enumerate((white,pink,tan)):
    piv={}
    outfit(piv,fur,idx==2)
    fit=head_and_neck(fur)
    vs=groups[body][0]
    start=len(vs)
    face(idx==2)
    if idx==0: peacock(piv)
    elif idx==1: flamingo()
    else:
        antelope()
        print('Ear height',max(fit(v)[2] for v in vs[start:]))
        horns()
    vs[start:]=[fit(v) for v in vs[start:]]
    if idx==1:
        for j in range(-2,3):
            oval((j*.109,.474,.612),(.131,.342,.096),pink,(-.44,0,-j*.23),n=14)
    elif idx==2:
        oval((0,.446,.631),(.111,.218,.102),white,(.55,0,0),n=12)
    save(names[idx],piv)
if 'sheet' in sys.argv: sheet()



