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
        p['Roughness'].default_value=.19 if c in (red,glass,ink,metal,gold,led,'191d29','131926') else .49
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
        height=1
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
        if key=='Bag':
            ob.parent=b.data.objects['ArmL']
            ob.location=(0,0,0)
        ob.select_set(True)
        objs.append(ob)
    b.ops.export_scene.gltf(filepath=str(root/'shop3d/models'/(name+'.glb')),export_format='GLB',use_selection=True,export_cameras=False)
    b.ops.object.select_all(action='DESELECT')
    groups.clear()
    return objs



def finish(name,piv):
    obs=save(name,piv)
    for ob in obs: ob.name=name+'_'+ob.name
    return obs

def loop(path,r,c,n=8):
    tube(path+[path[0],path[1]],r,c,n)

def owl(rich):
    global g
    g=body
    piv={}
    fur,shade,tip,face,coat,edge,vest,beak=(
        ('935936','603327','ca8952','ffebbf','173337','294749','295550','ffad32') if rich else
        ('736e69','473f40','b9afa2','efe6da','171921','303039','22232b','564840'))
    pants='20212a'
    oval((0,0,.531),(.545,.39,.27),pants)
    for i in range(-2,3):
        oval((i*.112,.42,.51+.02*abs(i)),(.115,.235,.07),shade,(-.59,0,-i*.21))
    zform([(.535,.501,.357,0),(.57,.59,.443,0),(.8,.59,.463,0),(1.16,.54,.405,0),(1.34,.433,.32,0)],coat,.85)
    patch([(-.33,-.36,1.27),(.33,-.36,1.27),(.248,-.445,.65),(.146,-.47,.55),(0,-.49,.634),(-.146,-.47,.55),(-.248,-.445,.65)],vest)
    patch([(-.38,-.34,1.35),(.38,-.34,1.35),(0,-.49,.925)],white)
    for s in (-1,1):
        def flap(seq,c): patch([(s*x,y,z) for x,y,z in seq],c)
        flap([(.012,-.492,1.25),(.36,-.382,1.354),(.166,-.477,1.087)],ivory)
        flap([(.34,-.37,1.32),(.465,-.31,1.15),(.38,-.39,1.14),(.437,-.364,1.09),(.117,-.495,.78)],edge)
        oval((s*.421,-.363,.745),(.115,.03,.033),edge,(0,-s*.11,s*.64),.35,n=16)
        if rich:
            oval((s*.137,-.538,1.194),(.122,.064,.102),'9f2026',(0,-s*.15,0),.52)
            for z in (.68,.84): disk((s*.313,-.434,z),(0,-1,0),.032,.03,gold,16)
        foot='Left' if s<0 else 'Right'
        g=foot
        piv[g]=(s*.292,-.09,.18)
        oval((s*.292,0,.345),(.204,.231,.244),pants,p=.68)
        oval((s*.292,0,.183),(.16,.185,.046),ink,p=.55)
        oval((s*.292,-.064,.099),(.174,.218,.097),beak)
        for j in (-1,0,1):
            x=s*.292+.135*j
            y=-.291+.058*abs(j)
            oval((x,y+.091,.073),(.072,.153,.073),beak,(0,0,j*.27),n=16)
            tube([(x,y,.091),(x+.013*j,y-.055,.077),(x+.025*j,y-.097,.008)],[.053,.041,.005],shade)
        g='ArmL' if s<0 else 'ArmR'
        piv[g]=(s*.55,0,1.02)
        hand=fur if rich else ivory
        y=-.344 if rich and s>0 else -.165
        z=.95 if rich and s>0 else .751
        x=s*.809 if rich else s*.732
        path=smooth([(s*.39,0,1.151),(s*.596,-.015,1.091),(x*.922,y*.55,z+.137),(x,y,z)],3)
        tube(path,[.164,.187,.196,.202,.199,.192,.186,.179,.177,.175],coat,24)
        axis=(path[-1]-path[-2]).normalized()
        disk(path[-1],axis,.168,.079,white)
        if rich and s>0: g='Grip'
        zh=z-.121
        oval((x,y,zh),(.146,.141,.154),hand)
        for j in (-1,0,1):
            oval((x+j*.084,y-.067,zh-.065),(.055,.078,.106),hand,(.24,0,0),n=16)
        oval((x-s*.115,y-.101,zh+.003),(.063,.078,.101),hand,(0,-s*.45,0),n=16)
        g=body
    flap([(.299,-.424,1.008),(.412,-.37,1.088),(.455,-.344,1.006)],white)
    for z in (.72,.858): disk((0,-.498,z),(0,-1,0),.032,.025,gold if rich else ink,16)
    if rich:
        oval((0,-.567,1.19),(.073,.057,.071),'c43832',p=.59)
        tube(smooth([(0,-.515,.73),(.148,-.495,.653),(.31,-.451,.784)]),.012,gold)
        g='Cane'
        disk((.809,-.344,.398),(0,0,1),.036,.766,'492720')
        for z in (.049,.625): disk((.809,-.344,z),(0,0,1),.048,.098,gold)
        oval((.809,-.344,.726),(.13,.156,.116),gold)
        g='Bag'
        piv[g]=piv['ArmL']
        x=-.843
        tube(smooth([(x,-.31,.475),(x,-.295,.588),(x,-.025,.588),(x,-.01,.475)]),.034,brown)
        oval((x,-.158,.314),(.113,.339,.206),'6f301c',p=.24)
        oval((x-.014,-.158,.409),(.118,.345,.116),'94462a',p=.26)
        for i in (-1,1):
            for j in (-1,1): oval((x,-.158+i*.308,.315+j*.17),(.116,.038,.041),gold,p=.4,n=12)
        for i in (-1,1): oval((x+i*.126,-.158,.32),(.021,.056,.06),gold,p=.32,n=16)
        g=body
    else:
        patch([(-.054,-.51,1.21),(.054,-.51,1.21),(.072,-.511,1.05),(0,-.515,.956),(-.072,-.511,1.05)],ink)
        oval((0,-.514,1.21),(.069,.041,.07),ink,(0,.78,0),.5)
    # Facial discs, brow plumes and folded cheek feathers.
    oval((0,0,1.923),(.762,.589,.658),fur,p=.87,n=40)
    oval((0,-.347,1.691),(.559,.241,.368),face)
    for s in (-1,1):
        for j in range(3):
            tube([(s*(.569+j*.03),-.09,2.084-j*.15),(s*(.693-j*.011),-.115,1.914-j*.142),(s*(.796-j*.039),-.131,1.766-j*.15)],[.128,.098,.006],fur if j!=1 else shade)
        oval((s*.312,-.446,1.883),(.373,.183,.387),face,(0,s*.22,s*.31),.88,32)
        x=s*.291
        for y,r,d,c in [(-.61,.192,.053,shade),(-.647,.169,.04,'ffcf61'),(-.675,.127,.046,'181319')]:
            oval((x,y,1.936),(r,d,r),c,n=32)
        oval((x-.049,-.718,1.996),(.036,.015,.036),ivory,n=16)
        oval((x+.053,-.715,1.897),(.014,.009,.014),white,n=12)
        for j in range(2):
            tube([(s*.245,-.539,2.184),(s*.513,-.42,2.288),(s*.674,-.29,2.337+j*.086),(s*.758,-.224,2.399+j*.161)],[.037,.088,.064,.004],tip if j else shade)
        tube([(0,-.61,2.049),(s*.151,-.589,2.195),(s*.341,-.518,2.28),(s*.469,-.435,2.324)],[.008,.048,.031,.002],face)
        for i in range(3):
            oval((s*(.063+i*.098),-.532+.046*i,2.257+.067*i),(.022,.022,.059),tip,(.52,s*.65,0),n=12)
    tube([(0,-.569,1.818),(0,-.656,1.789),(0,-.731,1.739),(0,-.722,1.617)],[.084,.116,.079,.008],beak,12)
    if rich:
        loop([(.291+.225*x,-.736,1.936+.225*z) for x,z in ring(48)],.026,gold)
        oval((.522,-.735,1.944),(.042,.03,.039),gold)
        cord=smooth([(.526,-.727,1.944),(.576,-.686,1.539),(.653,-.549,1.413),(.676,-.302,1.663)],9)
        tube(cord,.012,gold)
        for pt in cord[::2]: oval(pt,(.018,)*3,gold,n=8)
    else:
        oval((0,-.406,2.302),(.507,.397,.063),ink,(.109,0,0),.65)
        zform([(2.305,.48,.47,0),(2.41,.52,.51,0),(2.557,.667,.586,-.028),(2.657,.529,.494,-.043),(2.747,.061,.07,-.052)],coat,.8)
        zform([(2.331,.519,.501,0),(2.433,.553,.539,0)],ink,.81)
        for z,r in [(2.355,.517),(2.431,.541)]: loop([(r*x,r*y,z) for x,y in ring(40,.81)],.012,edge)
        disk((0,-.608,2.5),(0,-1,0),.081,.034,gold)
        oval((0,-.635,2.5),(.036,.013,.046),edge,(0,.785,0),.32,n=12)
        for vs,fs,cs in groups.values(): vs[:]=[V(v)*.854 for v in vs]
        piv={k:V(v)*.854 for k,v in piv.items()}
    return finish('investor_owl' if rich else 'secretary_owl',piv)

boss=owl(True)
driver=owl(False)


# Build nose-first along +X, then reflect X before export to face -X.
g=body
paint='131926'
trim='717b89'
leather='bd8555'
cream='edc595'
glass='344758'
piv={'Door':(1.54,-1.71,1.2),'RearDoor':(-1.97,1.71,1.2)}
def box(x,y,z,a,d,h,c,p=.24):
    oval((x,y,z),(a,d,h),c,p=p,n=24)

# Arched quarter panels with recessed wheel wells.
axles=[-2.86,2.82]
for a in axles:
    s=1 if a>0 else -1
    sections=[]
    for i in range(73):
        u=-.855+(2.48 if s>0 else 2.44)*i/72
        x=a+s*u
        end=max(0,(u-1.27)/.36)
        w=1.779-.181*end**2
        top=1.766-.13*end**2-.066*max(0,u)
        low=.35 if abs(u)>.807 else .737+sqrt(.808**2-u*u)
        profile=[(0,top+.05),(.51,top+.036),(.82,top),(.941,top-.035),(.99,top-.092),(1,min(top-.118,low+.15)),(.993,low+.034),(.963,low),(.72,low),(.714,.347),(0,.347)]
        sections.append([(x,w*t,z) for t,z in profile]+[(x,-w*t,z) for t,z in profile[-2:0:-1]])
    loft(sections,paint)
    for side in (-1,1):
        tube([(a+.818*cos(i*pi/48),side*1.76,.738+.818*sin(i*pi/48)) for i in range(49)],.026,trim)
        disk((a,1.253*side,.787),(0,1,0),.722,.089,ink)
        g='Wheel'+('Front' if s>0 else 'Rear')+('L' if side<0 else 'R')
        piv[g]=(a,side*1.54,.737)
        def rim(seq,c):
            loft([[(a+r*x,side*y,.737+r*z) for x,z in ring(48)] for r,y in seq],c,True)
        rim([(.48,1.31),(.671,1.31),(.729,1.38),(.737,1.433),(.737,1.726),(.703,1.788),(.64,1.824),(.484,1.826)],rubber)
        rim([(.445,1.32),(.504,1.321),(.52,1.83),(.497,1.853),(.454,1.853),(.441,1.818)],metal)
        disk((a,side*1.783,.737),(0,1,0),.474,.067,trim)
        for i in range(14):
            t=tau*i/14
            oval((a+.397*sin(t),side*1.817,.737+.397*cos(t)),(.033,.012,.052),ink,(0,t,0),.65,12)
        oval((a,side*1.818,.737),(.343,.091,.343),metal,n=32)
        disk((a,side*1.909,.737),(0,1,0),.124,.02,paint)
        oval((a,side*1.923,.737),(.055,.014,.055),gold,(0,pi/4,0),.34,n=12)
        g=body

box(0,0,.406,2.086,1.733,.14,paint)
box(-.21,0,.539,1.88,1.56,.04,'513634')
box(1.772,0,1.059,.227,1.766,.716,paint)
box(1.483,0,1.443,.231,1.472,.156,leather)
box(-1.99,0,1.175,.12,1.61,.605,leather)
for x in (-1.337,.425):
    for s in (-1,1):
        y=.752*s
        box(x,y,.806,.517,.61,.177,cream)
        oval((x-.414,y,1.29),(.15,.618,.528),leather,(0,-.153,0),.38)
        for j in range(-2,3):
            oval((x-.301,y+.19*j,1.336),(.061,.098,.445),cream,(0,-.153,0),.48,n=16)
        box(x-.518,y,1.871,.123,.356,.179,cream,.53)
tube([(1.45,-.762,1.26),(1.104,-.762,1.447)],.06,ink)
loop([(1.104-.124*z,-.762+.305*y,1.447+.276*z) for y,z in ring(32)],.037,brown)
for j in (-1,1): tube([(1.104,-.762,1.447),(1.104,-.762+j*.296,1.447)],.036,trim)

# Fixed roof and sloping screens. Side glazing travels with the doors.
box(-.584,0,2.617,1.91,1.456,.124,paint,.37)
for a,bx in [(1.821,1.234),(-2.861,-2.385)]:
    loft([[(x+dx,y*w,z) for dx,y in [(-.035,-1),(.035,-1),(.035,1),(-.035,1)]] for x,w,z in [(a,1.486,1.732),(bx,1.371,2.582)]],glass)
    for s in (-1,1):
        tube([(a,s*1.483,1.731),(bx,s*1.369,2.576)],.083,paint)
        tube([(a,s*1.539,1.746),(bx,s*1.427,2.567)],.021,metal)
    tube([(a,-1.49,1.755),(a,1.49,1.755)],.028,metal)
for s in (-1,1):
    box(0,s*1.738,.427,2.035,.055,.049,metal)
    def pane(verts,c):
        def pt(x,z,d=0): return (x,s*(1.608-.237*(z-1.731)+d),z)
        loft([[pt(x,z,d) for x,z in verts] for d in (-.052,0)],c)
        loop([pt(x,z) for x,z in verts],.049,paint)
        loop([pt(x,z,.041) for x,z in verts],.017,metal)
    pane([(-2.827,1.76),(-1.99,1.76),(-1.99,2.546),(-2.362,2.546)],paint)
    pane([(1.545,1.76),(1.804,1.76),(1.545,2.128)],paint)
    for front,l,r in [(True,-.199,1.537),(False,-1.973,-.221)]:
        g=('Door' if s<0 else body) if front else ('RearDoor' if s>0 else body)
        x=(l+r)/2
        w=(r-l)/2
        box(x,s*1.641,1.126,w,.132,.636,paint,.155)
        box(x,s*1.514,1.133,w*.947,.057,.527,cream,.225)
        box(x,s*1.437,1.057,.484,.094,.074,leather)
        box(x,s*1.452,1.446,w*.89,.037,.054,brown)
        box(x,s*1.772,1.613,w,.022,.021,metal)
        box(x,s*1.775,1.551,w,.012,.009,gold)
        hx=l+.291 if front else r-.291
        box(hx,s*1.786,1.395,.198,.044,.046,metal,.51)
        box(hx,s*1.411,1.321,.138,.036,.031,metal)
        if front:
            pane([(l,1.74),(r,1.74),(r,2.127),(1.218,2.547),(l,2.547)],glass)
            tube([(1.316,s*1.695,1.677),(1.278,s*1.954,1.856)],.045,metal)
            box(1.278,s*2.021,1.871,.105,.181,.12,metal,.51)
            box(1.183,s*2.021,1.871,.021,.15,.092,glass,.53)
        else: pane([(l,1.74),(r,1.74),(r,2.547),(l,2.547)],glass)
        g=body

# Wing-shaped grille with nested chevrons and a gilded owl finial.
for sign in (-1,1):
    box(sign*4.438,0,.553,.136,1.717,.113,metal,.39)
    box(sign*4.493,0,.391,.052,1.322,.051,ink)
    for s in (-1,1):
        box(sign*4.566,s*.94,.576,.075,.073,.198,metal,.43)
for s in (-1,1):
    oval((2.962,s*.533,1.79),(1.256,.031,.032),trim,(0,.029,0))
    for y,z,r in [(1.19,1.266,.303),(1.445,.899,.093)]:
        for x,k,c in [(4.442,1.1,paint),(4.483,1,metal),(4.512,.843,trim),(4.527,.751,led)]:
            disk((x,s*y,z),(1,0,0),r*k,.064,c)
        oval((4.558,s*y,z),(.048,r*.67,r*.67),led)
    box(4.485,s*1.127,.838,.038,.172,.038,'ffae36')
    box(3.842,s*1.776,1.219,.127,.024,.042,'ffae36')
    box(-4.46,s*1.302,1.102,.063,.186,.349,metal,.49)
    box(-4.512,s*1.302,1.12,.048,.154,.308,dark,.47)
    for z in (.977,1.156,1.312): box(-4.556,s*1.302,z,.022,.131,.047,'ff4635',.52)
    disk((-4.483,s*1.292,.333),(1,0,0),.097,.216,metal)
    disk((-4.596,s*1.292,.333),(1,0,0),.072,.011,ink)
box(-4.46,0,1.283,.045,1.063,.038,metal)
box(-4.46,0,.927,.048,.492,.165,ink)
box(-4.51,0,.927,.01,.414,.116,cream)
outline=[(-.8,1.514),(-.71,1.612),(0,1.533),(.71,1.612),(.8,1.514),(.667,.864),(0,.706),(-.667,.864)]
loft([[(x,y,z) for y,z in outline] for x in (4.366,4.516)],ink)
loop([(4.529,y,z) for y,z in outline],.044,metal)
for j in range(6):
    z=.807+j*.123
    w=.622+.022*j
    tube([(4.544,-w,z+.133),(4.544,0,z),(4.544,w,z+.133)],.022,trim if j%2 else metal)
oval((4.572,0,1.224),(.036,.117,.117),gold,(pi/4,0,0),.29)
disk((4.074,0,1.773),(0,0,1),.133,.089,gold)
oval((4.074,0,1.929),(.091,.121,.157),gold)
oval((4.074,0,2.043),(.117,.153,.121),gold)
for s in (-1,1):
    tube([(4.069,s*.082,2.093),(4.069,s*.168,2.198)],[.069,.003],gold)
    oval((4.167,s*.061,2.053),(.028,.049,.051),ink,n=16)
    oval((4.191,s*.061,2.053),(.013,.024,.024),gold,n=12)
    tube([(4.074,s*.074,1.929),(4.023,s*.21,1.977),(3.966,s*.307,2.096)],[.064,.044,.003],gold)
tube([(4.172,0,2.023),(4.23,0,1.975)],[.034,.002],gold)
# Keep the wheel, steering column and driver door on Blender -Y (Godot +Z).
for vs,fs,_ in groups.values():
    vs[:]=[(-x,y,z) for x,y,z in vs]
    fs[:]=[face[::-1] for face in fs]
piv={key:(-x,y,z) for key,(x,y,z) in piv.items()}
car=finish('luxury_sedan',piv)

if 'sheet' not in sys.argv:
    print('Three models exported.')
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
for model,views,h in [(boss,[(-6,3,0,4,1.52),(-2,3,39,10,1.5)],1.32),
                      (driver,[(2,3,0,4,1.52),(6,3,-39,10,1.5)],1.18),
                      (car,[(-3.9,-1.75,50,17,.89),(4.08,-1.75,166,19,.742)],1.29)]:
    for ob in model:
        ob.hide_render=True
        for x,z,yaw,pitch,k in views:
            q=place(b.data.objects.new('View',ob.data),(0,0,0))
            if yaw == 166:
                ob.rotation_euler.z = {'luxury_sedan_Door':-1.08,'luxury_sedan_RearDoor':-1.08}.get(ob.name,0)
                b.context.view_layer.update()
            q.matrix_world=M.Translation((x,0,z))@M.Scale(k,4)@M.Rotation(radians(pitch),4,'X')@M.Rotation(radians(yaw),4,'Z')@M.Translation((0,0,-h))@ob.matrix_world
scene.render.resolution_x=2400
scene.render.resolution_y=1680
scene.render.resolution_percentage=50 if 'draft' in sys.argv else 100
scene.render.filepath=str(root/'outputs/investors.png')
b.ops.render.render(write_still=True)




