"""Blender 5, background mode. Pass -- sheet for a studio proof."""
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
white,ivory,navy,lapel,ink,gold,yellow,brown,tie='fff9eb','fffefa','263958','364e73','10131c','ffbb42','ffbb18','774329','d52436'
red,dark,glass,metal,rubber,led='e51a25','690e1b','29394d','ccd3dd','21212a','fffdee'
def mat(c):
    if c not in mats:
        m=b.data.materials.new(c)
        m.use_nodes=True
        p=m.node_tree.nodes['Principled BSDF'].inputs
        m.diffuse_color=[((int(c[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4)]+[1]
        p['Base Color'].default_value=m.diffuse_color
        p['Roughness'].default_value=.19 if c in (red,glass,ink,metal,gold,led,'191d29') else .49
        p['Metallic'].default_value=.72 if c in (gold,metal,'717b89') else .23 if c in (red,glass) else 0
        if c in (led,'ff4635'):
            p['Emission Color'].default_value=m.diffuse_color
            p['Emission Strength'].default_value=.6
        mats[c]=m
    return mats[c]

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
def save(name,pivots):
    objs=[]
    for key,(vs,fs,cs) in groups.items():
        pivot=V(pivots.get(key,(0,0,0)))
        me=b.data.meshes.new(key)
        # Match the original standing heights without moving rig pivots.
        height=2.61/2.63285 if name=='merchant_eagle' else 2.313/2.36628
        me.from_pydata([V((x,y,z*height if not key.startswith('Wheel') else z))-pivot for x,y,z in vs],[],fs)
        colors=list(dict.fromkeys(cs))
        for col in colors: me.materials.append(mat(col))
        me.polygons.foreach_set('material_index',[colors.index(c) for c in cs])
        bm=bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        for e in bm.edges:
            e.smooth=e.calc_face_angle(0)<1.03
        for f in bm.faces: f.smooth=True
        bm.to_mesh(me)
        bm.free()
        ob=b.data.objects.new(key,me)
        assert ob.name==key
        scene.collection.objects.link(ob)
        ob.location=pivot
        ob.select_set(True)
        objs.append(ob)
    b.ops.export_scene.gltf(filepath=str(root/'shop3d/models'/(name+'.glb')),export_format='GLB',use_selection=True,export_cameras=False)
    b.ops.object.select_all(action='DESELECT')
    groups.clear()
    return objs

piv={}
# Jacket, trousers and fan of tail feathers
oval((0,.02,.555),(.49,.365,.29),navy)
for i in range(-2,3):
    oval((i*.128,.514,.49+abs(i)*.025),(.14,.345,.067),white,(-.52,0,-i*.19))
zform([(.491,.45,.31,0),(.509,.554,.39,0),(.57,.56,.402,0),(1.06,.515,.373,0),(1.29,.505,.34,0),(1.39,.36,.286,0)],navy,.88)
patch([(-.34,-.303,1.38),(.34,-.303,1.38),(0,-.402,.894)],ivory)
patch([(-.051,-.394,1.23),(.051,-.394,1.23),(.085,-.41,1.022),(0,-.414,.918),(-.085,-.41,1.022)],tie)
oval((0,-.394,1.246),(.083,.047,.071),tie,(0,.785,0),.53)
for s in [-1,1]:
    def flap(seq,col):
        patch([(x*s,y,z) for x,y,z in seq],col)
    flap([(.013,-.403,1.32),(.308,-.315,1.384),(.15,-.4,1.166)],ivory)
    flap([(.305,-.334,1.388),(.427,-.273,1.234),(.338,-.336,1.216),(.395,-.311,1.151),(0,-.431,.857)],lapel)
    oval((.393*s,-.326,.73),(.106,.026,.038),lapel,(0,-s*.08,s*.53),.34)
    oval((s*.052,-.412,.753+s*.067),(.031,.014,.031),'172640')
    foot='Left' if s<0 else 'Right'
    arm='ArmL' if s<0 else 'ArmR'
    piv[foot]=(s*.31,-.105,.18)
    piv[arm]=(s*.66,0,.84)
    g=foot
    oval((.265*s,.0,.354),(.199,.259,.235),navy,p=.59)
    oval((.275*s,-.062,.094),(.178,.231,.09),yellow)
    for i in [-1,0,1]:
        x=.303*s+i*.117
        y=-.263+.035*abs(i)
        oval((x,y,.067),(.078,.166,.067),yellow,(0,0,i*.27+s*.16))
        oval((x+i*.041+s*.024,y-.146,.047),(.04,.061,.046),'69412d',(.31,0,i*.27+s*.16))
    g=arm
    path=smooth([(.406,.025,1.252),(.535,.018,1.192),(.697,.008,1.017),(.715,-.131,.941),(.652,-.295,.846)] if s>0 else [(-.407,0,1.24),(-.542,0,1.15),(-.642,-.043,.963),(-.69,-.127,.764)])
    tube(path,[.124+.046*sin(pi*i/(len(path)-1)) for i in range(len(path))],navy,24)
    w=(path[-1]-path[-2]).normalized()
    o=path[-1]
    disk(o,w,.13,.045,ivory)
    oval(o+w*.12,(.111,.108,.143),brown,(.25 if s<0 else -.61,.14*s,0))
    for i in [-1,0,1]:
        oval(o+w*.18+V((i*.055,0,.022*abs(i))),(.051,.083,.101),brown,(-.45 if s>0 else .19,-s*.14,0))
    oval(o+w*.1+V((-s*.085,-.053,0)),(.051,.054,.092),brown)
    if s>0:
        q=o+w*.047
        disk(q,w,.133,.071,gold)
        v=V((.36,-.62,.64)).normalized()
        q+=v*.12
        disk(q,v,.084,.045,gold)
        disk(q+v*.025,v,.064,.01,ivory)
        for a in [(.035,.018,0),(-.022,.027,.039)]:
            tube([q+v*.033,q+v*.033+V(a)],.006,navy)
    g=body

g='Plumage'
# Rounded crown, swept tufts and overlapping cheek plumage
oval((0,0,1.937),(.766,.68,.629),white,p=.94,n=64)
for s in [-1,1]:
    for j in range(5):
        a=.29+j*.305
        oval((s*.593*sin(a),-.502*cos(a),1.613+.053*j),(.155,.15,.212),white,(.32*cos(a),-.38*s*sin(a),0))
    for j in range(4):
        oval((s*(.658-.046*j),.075+.134*j,1.863),(.11,.167,.26),white,(.54,-s*.22,0))
    for i in range(2):
        oval((s*(.661+.014*i),-.194,1.688+i*.127),(.088,.166,.151),white,(.52,-s*.59,0))
for i in range(-3,4):
    oval((i*.102,-.443+.017*i*i,1.456+.012*abs(i)),(.103,.12,.125),white,(.39,-.22*i,0))
for i in range(3):
    oval((i*.11-.067,.03+i*.06,2.538-i*.033),(.077,.221,.074),white,(.324,-.19,-.65))
# Fuse the feather roots, then retain a soft scalloped edge.
vs,fs,cs=groups.pop(g)
head=b.data.meshes.new('Feathers')
head.from_pydata(vs,[],fs)
temp=b.data.objects.new('Feathers',head)
scene.collection.objects.link(temp)
b.context.view_layer.objects.active=temp
temp.select_set(True)
head.remesh_voxel_size=.014
b.ops.object.voxel_remesh()
for kind,amount in [('SMOOTH',8),('DECIMATE',.17)]:
    mod=temp.modifiers.new(kind,kind)
    if kind=='SMOOTH':
        mod.iterations=amount
        mod.factor=.88
    else: mod.ratio=amount
    b.ops.object.modifier_apply(modifier=kind)
g=body
mesh([v.co.copy() for v in temp.data.vertices],[list(f.vertices) for f in temp.data.polygons],white)
b.data.objects.remove(temp,do_unlink=True)
# Upper bill continuous from broad cheeks to hooked tip, sectioned along Y
def bill(seq,c):
    loft([[(x*w,-d,z+y*h) for x,y in ring(36,.91)] for d,z,w,h in smooth(seq,5)],c)
bill([(.545,1.708,.187,.094),(.692,1.71,.238,.094),(.847,1.706,.14,.06),(.966,1.716,.025,.017)],'ec8914')
bill([(.543,1.818,.146,.13),(.673,1.829,.299,.126),(.753,1.832,.266,.14),(.855,1.826,.187,.137),(.955,1.785,.131,.111),(1.003,1.728,.089,.079),(1.025,1.648,.045,.052),(1.003,1.575,.004,.006)],yellow)
for s in [-1,1]:
    oval((s*.144,-.841,1.924),(.018,.009,.031),'ad590d',(-.49,0,s*.46))
    # Wrap the frames around the cheek. The back surface clears the crown.
    def lens(u,v,d):
        x=.379+.328*u*(1+.087*v)
        z=2.053+.216*v+.023*u
        depth=.704-.476*x*x-.48*(z-1.94)**2-.044*(x/.71)**6+d
        return (s*x,-depth,z)
    def rim(profile,c):
        loft([[lens(x*r,y*r,d) for x,y in ring(48,.655)] for r,d in profile],c,True)
    rim([(1,0),(1.014,.031),(1,.063),(.967,.077),(.863,.077),(.84,.06),(.84,.006)],'101014')
    loft([[lens(x*r,y*r,.046+.029*(1-r*r)) for x,y in ring(48,.655)] for r in [.89,.77,.59,.36,.125,.01]],'191d29')
    for i in [0,1]:
        tube([lens(-.57+i*.18,.14+i*.19,.069),lens(-.25+i*.12,.63,.069)],.009 if i else .014,'697585')
    oval(lens(.839,.704,.082),(.024,.015,.012),metal)
    tube(smooth([(s*.67,-.432,2.195),(s*.721,-.334,2.18),(s*.762,-.098,2.13),(s*.763,.163,2.09),(s*.733,.295,1.99)]),(.026,.046),'101014',16,(1,0,0))
tube(smooth([(-.116,-.728,2.198),(0,-.718,2.173),(.116,-.728,2.198)]),.044,'101014',20)
eagle=save('merchant_eagle',piv)
# Release Blender's unique IDs so both exported scenes have a Body node.
for ob in eagle:
    ob.name='Eagle_'+ob.name
    ob.data.name=ob.name


# Coupe. A continuous shoulder and wheel cutouts share the same sections.
piv={'Door':(.98,1.51,1.22)}
axles=(-2.56,2.525)
def bell(x,a,w):
    return exp(-((x-a)/w)**2)
def width(x):
    return 1.636+.142*bell(x,-2.49,1.2)+.115*bell(x,2.47,1.04)-.21*(abs(x)/3.72)**10
def deck(x):
    return 1.432-.047*x-.24*(abs(x)/3.71)**8
def shoulder(x):
    return 1.454+.242*bell(x,-2.6,1.22)+.246*bell(x,2.46,1.04)-.45*(abs(x)/3.72)**10
def bonnet(x,v):
    return deck(x)+(shoulder(x)-deck(x))*exp(-((abs(v)-.776)/.224)**2)
def X(x,v):
    return x-copysign((.32 if x>0 else .21)*abs(v)**3*(abs(x)/3.72)**6,x)
def arch(x):
    d=min(abs(x-a) for a in axles)
    return .755+sqrt(max(0,.811**2-d*d)) if d<=.811 else max(.295,.737-6*(d-.811))
def section(x):
    w=width(x)
    h=shoulder(x)
    z=arch(x)
    row=[(X(x,v),v*w,bonnet(x,v)) for v in [i*.04 for i in range(-20,21)]]
    side=[(.873,h-.026),(.933,h-.066),(.974,h-.119),(.994,h-.179)]
    # compress the side band at the apex of each arch
    side=[(y,max(t,z+(h-z)*a)) for (y,t),a in zip(side,[.83,.56,.29,.12])]
    side.extend([(1,z+(side[-1][1]-z)*.66),(.998,z+(side[-1][1]-z)*.28),(.988,z+.006),(.963,z-.018),(.72,z-.016),(.69,.291)])
    return row+[(X(x,y),y*w,t) for y,t in side]+[(X(x,y),-y*w,t) for y,t in side[::-1]]
xs=sorted(set([i*.036 for i in range(-100,101)]+[a+.811*cos(i*pi/44) for a in axles for i in range(45)]+[a+s*.885 for a in axles for s in [-1,1]]))
rows=[section(x) for x in xs]
for s in [-1,1]:
    src=rows[0 if s<0 else -1]
    for dx,k in [(.057,.982),(.091,.931),(.107,.846),(.115,.67),(.12,.35),(.121,.07)]:
        line=[(s*(3.6+dx)-s*(.32 if s>0 else .21)*(abs(y)/width(3.6))**3*k**3,y*k,.751+(z-.751)*k) for x,y,z in src]
        if s<0: rows.insert(0,line)
        else: rows.append(line)
loft(rows,red)
oval((0,0,.309),(3.42,1.285,.095),ink,p=.37,n=40)

# Roof with windscreen, backlight and painted cant rails on one surface
# (station, crown height, half width, sill height)
spec=[(-3.11,1.559,1.13,1.327),(-2.72,1.687,1.27,1.387),(-2.29,1.879,1.345,1.379),(-1.31,2.273,1.39,1.371),(-1.165,2.312,1.394,1.364),(-.68,2.366,1.402,1.348),(-.037,2.324,1.42,1.328),(.158,2.254,1.429,1.323),(1.369,1.509,1.449,1.265),(1.625,1.353,1.426,1.234)]
stations=smooth(spec,10)
def roof(x,t,s,offset=0):
    j=next((j for j in range(len(stations)-1) if stations[j+1][0]>=x),len(stations)-2)
    a,l=stations[j:j+2]
    _,h,w,z=a.lerp(l,(x-a[0])/(l[0]-a[0]))
    return (x,s*(w*(1-.203*t**1.42)+offset),z+(h-z)*t)
def crown(row):
    x,h,w,z=row
    # Sweep the windshield foot forward and round the upper corners.
    bend=.16*bell(x,1.38,.55)+.042*bell(x,.101,.32)-.121*bell(x,-2.62,.65)-.045*bell(x,-1.26,.4)
    drop=min(.065,.079*(h-z))
    top=[(x+bend*(1-(v/.752)**4),v*w,h-drop*v*v/.566+bend*(1-(v/.752)**4)*(.36 if x<-.7 else -.526)*min(1,abs(x+.58))) for v in [i*.047 for i in range(-16,17)]]
    edge=[(.787,h-drop*1.18),(.813,h-drop*1.52)]
    edge.extend([(1-.203*t**1.42,z+(h-z)*t) for t in [.84,.72,.6,.48,.36,.24,.12,0]])
    return top+[(x,y*w,v) for y,v in edge]+[(x,-y*w,v) for y,v in edge[::-1]]
rows=[crown(r) for r in stations]
colors=[]
for i in range(len(rows)-1):
    for j in range(len(rows[0])):
        window=(12<=i<31 or 69<=i<82) and j<32
        colors.append((ink if j in (0,31) or i in (12,30,69,81) else glass) if window else red)
loft(rows,colors+[red,red])
for s in [-1,1]:
    # Fitted side glass, rubber gasket and rear quarter divider
    door='Door' if s>0 else body
    coords=[(-2.24,.262),(-2.13,.45),(-1.54,.708),(-1.12,.808),(-.5,.83),(-.048,.811),(.228,.778),(.81,.623),(1.116,.444),(1.133,.297),(.908,.21),(-.37,.135),(-1.45,.139),(-2.05,.173)]
    outline=smooth(coords[-1:]+coords+coords[:2],4)[4:-5]
    def surface(x,t,d):
        return roof(x,t,s,d)
    def pane(k,c,d):
        # radial tessellation follows both curves of the cabin
        loft([[surface(-.51+(x+.51)*r,.452+(t-.452)*r,d) for x,t in outline] for r in [k*(1-i/20) for i in range(20)]+[.001]],c)
    pane(1,ink,.026)
    pane(.929,glass,.044)
    tube([surface(-.813+.118*t,t,.057) for t in [.15,.3,.5,.67,.813]],.036,ink)
    # Door skin and sill
    g=door
    def skin(x,z,d):
        return (x,s*(width(x)-.033*(z-.74)**2-.093*max(0,z-1.18)*3+d),z)
    loop=[(-1.14,1.381),(-1.209,1.095),(-1.086,.625),(-.912,.419),(.815,.406),(1.04,.532),(1.218,1.144),(1.107,1.387),(.1,1.424)]
    edge=smooth(loop[-1:]+loop+loop[:2],5)[5:-6]
    loft([[skin(x*r,.928+(z-.928)*r,d) for x,z in edge] for r,d in [(1,-.113),(1,.008),(.982,.025),(.9,.035),(.67,.037),(.44,.037),(.17,.037),(.01,.037)]],red)
    tube([skin(x,z,.013) for x,z in edge+[edge[0]]],.009,dark,8)
    oval((-.849,s*1.722,1.173),(.202,.032,.063),dark)
    oval((-.85,s*1.755,1.19),(.189,.036,.039),red)
    tube([(.91,s*1.397,1.449),(.973,s*1.72,1.557)],.06,red)
    oval((.937,s*1.811,1.605),(.15,.224,.119),red,(0,-.19,0))
    oval((.813,s*1.824,1.599),(.035,.176,.086),'717b89')
    g=body
    oval((0,s*1.592,.309),(1.72,.107,.092),red,p=.48)
    for a in axles:
        disk((a,s*1.333,.81),(0,1,0),.727,.21,ink,56)
        arc=[(a+.811*cos(t*pi/64),s*(width(a+.811*cos(t*pi/64))*.987),.755+.811*sin(t*pi/64)) for t in range(65)]
        tube(arc,.022,red)
        g=f"Wheel{int(a+3)}{'L' if s>0 else 'R'}"
        piv[g]=(a,s*1.522,.737)
        def wheelpart(y,r,d,c):
            disk((a,s*y,.737),(0,1,0),r,d,c,56)
        def wheelring(seq,c):
            loft([[(a+r*x,s*y,.737+r*z) for x,z in ring(64)] for r,y in seq],c,True)
        wheelring([(.491,1.289),(.662,1.29),(.72,1.334),(.737,1.4),(.737,1.683),(.72,1.753),(.675,1.795),(.565,1.807),(.503,1.79)],rubber)
        wheelring([(.48,1.54),(.536,1.54),(.538,1.792),(.526,1.816),(.485,1.815),(.462,1.776)],metal)
        wheelpart(1.674,.48,.057,ink)
        wheelpart(1.713,.404,.017,'717b89')
        oval((a-.307,s*1.739,.737),(.077,.044,.212),red,p=.5)
        for i in range(5):
            t=i*tau/5
            oval((a+.301*sin(t),s*1.78,.737+.301*cos(t)),(.084,.047,.236),metal,(0,t,0),.51)
        wheelpart(1.789,.173,.081,metal)
        wheelpart(1.835,.081,.019,'717b89')
        for i in range(5):
            t=(i+.5)*tau/5
            disk((a+.122*sin(t),s*1.836,.737+.122*cos(t)),(0,1,0),.021,.02,ink,8)
        g=body

# Front fascia, swept projector housings and lower intakes
def inset(side,y,z,w,h,col,depth,taper=0,p=.54):
    rows=[]
    for k,dx in [(1,-.132),(1,0),(.957,.019),(.819,.026),(.53,.027),(.06,.028)]:
        row=[]
        for u,v in ring(40,p):
            Y=y+u*w*k*(1+taper*v)
            row.append((side*(3.72+depth+dx-(.32 if side>0 else .21)*(abs(Y)/width(3.6))**3),Y,z+v*h*k))
        rows.append(row)
    loft(rows,col)
inset(1,0,.542,.677,.166,dark,.001,.135)
inset(1,0,.542,.623,.141,ink,.013,.135)
inset(1,0,.309,1.386,.048,ink,-.002)
inset(-1,0,.401,1.332,.144,ink,.003)
for s in [-1,1]:
    inset(1,s*1.05,.594,.272,.193,ink,.001,-.096)
    inset(1,s*1.068,.819,.264,.036,led,.007)
    # Headlamps angled upward along the fenders
    axis=V((.747,s*.304,.591)).normalized()
    center=V((3.435,s*1.111,1.211))
    for d,r,h,c in [(-.083,.295,.284,red),(.062,.272,.041,ink),(.084,.245,.033,metal),(.106,.206,.023,glass),(.119,.164,.019,led)]:
        disk(center+axis*d,axis,r,h,c,48)
    oval(center+axis*.119,(.162,.162,.052),led,(0,.92,s*.386),n=32)
    tube([(X(x,v),s*v*width(x),bonnet(x,v)+.004) for x,v in [(1.499+i*.035,.584-.104*(i/57)**3) for i in range(58)]],.009,dark)
    inset(-1,.997*s,1.096,.419,.145,dark,.007,.053)
    inset(-1,.997*s,1.096,.371,.106,'ff4635',.021,.08)
    inset(-1,.997*s,1.096,.313,.057,'ba0c1b',.032)
    inset(-1,.997*s,1.099,.25,.017,'ff8a65',.038)
    disk((-3.654,.944*s,.352),(1,0,0),.139,.238,metal)
    disk((-3.776,.944*s,.352),(1,0,0),.109,.02,ink)
    oval((-3.271,s*.966,1.502),(.151,.075,.207),red,(0,-.373,0),.52)

oval((-3.335,0,1.673),(.229,1.356,.072),red,(0,.119,0),.52,n=40)
car=save('scarlet_gt',piv)


if 'sheet' not in sys.argv:
    print('Both models exported.')
    sys.exit(0)
from mathutils import Matrix as M
scene.render.engine='CYCLES'
scene.cycles.samples=6 if 'draft' in sys.argv else 16
scene.cycles.use_denoising=True
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
scene.world=b.data.worlds.new('Studio')
scene.world.color=(.55,.59,.66)
def place(ob,pos):
    scene.collection.objects.link(ob)
    ob.location=pos
    return ob
cam=place(b.data.objects.new('Proof',b.data.cameras.new('Proof')),(0,-35,0))
cam.rotation_euler.x=pi/2
cam.data.type='ORTHO'
cam.data.ortho_scale=16
scene.camera=cam
for pos,power,size,h in [((-5,-6,9),1420,10,3),((8,-7,3),840,7,2),((0,3,8),1650,12,3),((6,-5,-6),550,6,2),((-7,-4,-3),600,5,2)]:
    l=b.data.lights.new('Softbox','AREA')
    l.energy=power
    l.shape='RECTANGLE'
    l.size=size
    l.size_y=h
    ob=place(b.data.objects.new('Light',l),pos)
    ob.rotation_euler=(-V(pos)).to_track_quat('-Z','Y').to_euler()
b.context.view_layer.update()
for model,views,h in [(eagle, [(-6.31,3.48,0,4,1.33),(-3.08,3.48,-90,4,1.33),(.04,3.48,180,4,1.33),(3.03,3.48,0,90,1.33),(6.13,3.48,-34,14,1.33)],1.31),
                     (car,[(-5.5,.28,-90,6,1.02),(0,.28,0,4,.79),(5.49,.28,90,6,1.02),(-3.96,-3.41,-38,21,.96),(3.95,-3.41,0,90,.92)],1.18)]:
    for ob in model:
        ob.hide_render=True
        for x,z,yaw,pitch,k in views:
            q=place(b.data.objects.new('View',ob.data),(0,0,0))
            q.matrix_world=M.Translation((x,0,z))@M.Scale(k,4)@M.Rotation(radians(pitch),4,'X')@M.Rotation(radians(yaw),4,'Z')@M.Translation((0,0,-h))@ob.matrix_world
scene.render.resolution_x=2400
scene.render.resolution_y=1680
scene.render.resolution_percentage=50 if 'draft' in sys.argv else 100
scene.render.filepath=str(root/'outputs/merchant2.png')
b.ops.render.render(write_still=True)
