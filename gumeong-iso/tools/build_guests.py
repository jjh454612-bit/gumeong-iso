"""Blender -b -t 6 -P tools/build_guests.py [-- preview]"""
import bpy as b
from math import sin, cos, pi, tau, sqrt, exp
from mathutils import Vector
from pathlib import Path
import sys, json, struct

root = Path(__file__).resolve().parents[1]
folder = root/'shop3d/models'
b.ops.wm.read_factory_settings(use_empty=True)
ink, milk, blush, gold = '38212A','FFF3D9','FD9292','FFB432'
fur = dict(sheep='FFF7E7', deer='CF834D', tiger='FF9B32',
           lion='FFC462', elephant='95B8D3', cheetah='FFCB56')
cloth = dict(sheep=('CE6895','FFBACA'), deer=('317B61','91CC94'),
             tiger=('235594','72C4EF'), lion=('B73849','F17852'),
             elephant=('347FA7','69C9CD'), cheetah=('168C87','FF774B'))
signs=(-1,1)

def material(c):
    if c not in b.data.materials:
        m=b.data.materials.new(c)
        m.diffuse_color=[((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(c)]+[1]
        m.roughness=.8
        m.use_nodes=True
        bs=m.node_tree.nodes.get("Principled BSDF")
        bs.inputs["Base Color"].default_value=m.diffuse_color
        bs.inputs["Roughness"].default_value=.8
    return b.data.materials[c]

# Coordinates in design space are right, forward, up.
def grid(c,n,m,fn,wrap=True,poles=False):
    verts,faces,colors=parts[group]
    prev=[]
    for j in range(m+1):
        row=[]
        for i in range(n+int(not wrap)):
            if i and ((poles and j==0) or (poles is True and j==m)):
                row.append(row[0])
            else:
                row.append(len(verts))
                x,y,z=fn(i/n,j/m)
                verts.append((x,-y,z))
        if j:
            for i in range(n):
                k=(i+1)%len(row)
                face=tuple(dict.fromkeys((prev[i],prev[k],row[k],row[i])))
                if len(face)>2:
                    faces.append(face)
                    colors.append(c((i+.5)/n,(j-.5)/m) if callable(c) else c)
        prev=row

def ball(c,x,y,z,a,bh=None,h=None,tilt=0,n=16,yaw=0):
    def fn(u,v):
        t,r=tau*u,pi*(v-.5)
        X,Y,Z=a*sin(t)*cos(r),(bh or a)*cos(t)*cos(r),(h or a)*sin(r)
        X,Z=X*cos(tilt)+Z*sin(tilt),Z*cos(tilt)-X*sin(tilt)
        return x+X*cos(yaw)+Y*sin(yaw),y+Y*cos(yaw)-X*sin(yaw),z+Z
    grid(c,n,n//2,fn,poles=True)

def tube(c,pts,r,n=10):
    path=list(map(Vector,pts))
    frames=[]
    for i,p in enumerate(path):
        t=(path[min(i+1,len(path)-1)]-path[max(i-1,0)]).normalized()
        if not i:
            a=Vector((0,1,0)) if abs(t.y)<.9 else Vector((1,0,0))
        a=(a-t*t.dot(a)).normalized()
        frames.append((a,a.cross(t)))
    def fn(u,v):
        i=round(v*(len(path)-1))
        a,d=frames[i]
        return path[i]+(a*cos(tau*u)+d*sin(tau*u))*(r[i] if isinstance(r,list) else r)
    grid(c,n,len(path)-1,fn)

def patch(c,fn,x,z,w,h,angle=0,n=12):
    def point(u,v):
        a,d=w*sin(tau*u)*v,h*cos(tau*u)*v
        return fn(x+a*cos(angle)+d*sin(angle),z+d*cos(angle)-a*sin(angle))
    grid(c,n,3,point,poles='center')

def head(t,z,off=0):
    k=(z-1.93)/.91
    r=sqrt(max(0,1-k*k))*(1-.095*k)+off
    return W*sin(t)*r,D*cos(t)*r,z

def stripe(c,fn,centers,widths):
    if centers[0][0]>centers[-1][0]:
        centers,widths=centers[::-1],widths[::-1]
    def point(u,v):
        i=round(v*(len(centers)-1))
        x,z=centers[i]
        return fn(x,z+(2*u-1)*widths[i])
    grid(c,3,len(centers)-1,point,False)  # orient along increasing longitude

def face():
    global W,D
    W,D={'lion':(.86,.78),'sheep':(.94,.79),'elephant':(.95,.85)}.get(kind,(1.105,.88))
    grid('FFDAB4' if sheep else skin,48,32,
         lambda u,v:head(tau*u,1.93-.91*cos(pi*v)),poles=True)
    for s in signs:
        if deer:
            ball('FFE3B6',s*.43,.657,1.81,.405,.191,.444,-s*.23,n=24)
        if cat:
            ball(milk,s*.478,.602,1.604,.481,.216,.241,s*.25,n=20)
            ball(milk,s*.834,.461,1.615,.22,.132,.112,s*.37)
        ex=.39 if W>1 else .345
        ey=head(.38,1.918)[1]+(.045 if deer else .008)
        ball(ink,s*ex,ey,1.913,.113,.064,.144,n=20,yaw=s*.32)
        ball('FFFFFF',s*ex-.029,ey+.058+s*.011,1.975,.032,n=10)
        if not cat:
            a=.59 if sheep or lion else .69
            x,y,z=head(s*a,1.724,.007)
            ball(blush,x,y+(.088 if deer else 0),z,.134,.036,.069,yaw=s*a)
    if elephant:
        trunk=[(0,.745,1.86),(0,.88,1.78),(0,.958,1.65),(0,1.03,1.5),
               (0,1.135,1.411),(0,1.258,1.41),(0,1.36,1.49),(0,1.42,1.6),
               (0,1.428,1.62),(0,1.41,1.59)]
        tube(skin,trunk,[.195,.212,.186,.165,.145,.125,.122,.144,.098,.001],20)
        for s in signs:
            ball('587891',s*.05,1.449,1.62,.033,.03,.021)
        for i in range(2):
            ball('7EA1BD',0,1.086+.056*i,1.74-.092*i,.082,.019,.015)
        return
    y=D+.008
    if not sheep:
        ball(milk,0,D-.056,1.658,.417,.171,.249,n=24)
        y=D+.121
        if cat or lion:
            for s in signs:
                ball('FFF9EC',s*.145,D+.038,1.695,.196,.108,.139)
            y+=.026
    if sheep: ball('FFE4C5',0,.733,1.668,.243,.061,.138)
    nose='905446' if sheep else ink
    ball(nose,0,y,1.775,.106 if sheep else .147,.071,.086,n=16)
    ball('AC7763',-.038,y+.064,1.805,.028,.012,.014,n=10)
    for s in signs:
        tube(nose,[(0,y,1.74),(0,y,1.671),(s*.049,y,1.625),
                   (s*.112,y-.009,1.619),(s*.167,y-.022,1.661)],[.015,.018,.017,.016,.008],8)

def crown():
    if sheep:
        ball(skin,0,-.189,2,.998,.778,.96,n=28)
        for j,(count,r,z,rad) in enumerate([(11,.56,2.72,.307),(14,.817,2.415,.304),
                                              (11,.86,2.04,.27),(10,.741,1.69,.259),(8,.52,1.41,.22)]):
            for i in range(count):
                t=tau*(i+.5*(j%2))/count
                if j>=2 and cos(t)>.595: continue
                ball(skin,sin(t)*r,cos(t)*r*.9-.042,z+.04*cos(5*t),rad,n=12)
        ball(skin,0,0,2.84,.48,.46,.254)
        for s in signs:
            ball(skin,s*1.055,.035,1.943,.355,.18,.151,s*1.3-pi/2)
            ball('F4AE90',s*1.132,.19,1.928,.194,.048,.074,s*.2)
            p=[]
            for i in range(35):
                t=i*.246-2.66
                r=.397-.0097*i
                p.append((s*(1.018+sin(t)*r),.18+.011*i,2.425+cos(t)*r))
            tube(lambda u,v:'D5A469' if round(v*34-.5)%4==1 else 'EFC68C',
                 p,[.173-.0029*i for i in range(35)],14)
            ball('EFC68C',*p[-1],.075)
    if lion:
        mane='A95629'
        ball(mane,0,-.181,1.987,1.19,.896,1.083,n=32)
        for j in range(3):
            for i in range(16-j*3):
                t=tau*(i+j*.44)/(16-j*3)
                r=[.969,.971,.62][j]
                ball(['BB632D','AB5524','AD5726'][j],r*sin(t),[.295,-.223,-.714][j],
                     1.983+.952*r*cos(t),.277,.373,.361,t+.32,n=14)
        ball(mane,0,-.928,2,.47,.24,.51)
    for s in signs:
        if deer:
            for c,y,a,h in [(skin,0,.283,.542),('8A462B',.148,.211,.412),('FFC993',.181,.17,.336)]:
                ball(c,s*1.037,y,2.536,a,.16 if y==0 else .056,h,s*1.014,n=20)
            for path in [[(.34,2.59),(.51,2.916),(.738,3.092),(.748,3.37)],
                         [(.53,2.92),(.454,3.14)],[(.73,3.09),(.953,3.187)]]:
                pts=[(s*x,-.113,z) for x,z in path]
                tube('F4D096',pts,[.105,.091,.084,.076] if len(path)>2 else [.08,.067])
                ball('F4D096',*pts[-1],.076)
        if elephant:
            def ear(u,v):
                t=u*tau
                r=sin(pi*v)
                x=-.544*r*sin(t)*(1+.2*cos(t))
                return s*1.063+x,-.13-.22*cos(pi*v)-.11*r**4*cos(pi*v)*5,1.988+.799*r*cos(t)+s*x*.16
            grid(lambda u,v:'C8CCDF' if v>.702 else skin,32,22,ear,poles=True)
        if cat or lion:
            x,z=(.874,2.755) if lion else (.851,2.548)
            offset=.408 if lion else 0
            ball(skin if lion else dark,s*x,offset+.099,z,.325,.192,.349,s*.5,n=20)
            ball('FFCD8F' if lion else skin,s*x,offset+.2,z-.033,.284,.128,.282)
            ball('F5967D',s*x,offset+.281,z-.027,.192,.071,.193)

def markings():
    surface=lambda t,z:head(t,z,.009)
    if deer:
        for x,z in [(0,2.27),(.17,2.51),(-.17,2.51),(.385,2.374),(-.385,2.374)]:
            patch(milk,surface,x,z,.061,.067)
    if tiger:
        for center in [0,pi]:
            for j in range(3):
                stripe(dark,surface,[(center+i*.063,2.319+j*.179-.074*(i/7)**2)
                       for i in range(-7,8)],[.002+.059*sin(pi*i/14)**.69 for i in range(15)])
            grid(dark,4,18,lambda u,v:head(center+(u-.5)*(.018+.298*sqrt(v)),2.126+.71*v,.016),False)
        for s in signs:
            for j in range(3):
                stripe(dark,surface,[(s*(.875+.098*i),1.645+.198*j+.145*sin(pi*i/15))
                       for i in range(15)],[.003+.086*sin(pi*i/14) for i in range(15)])
            patch(milk,surface,s*.414,2.146,.101,.041)
    if cheetah:
        for j,(z,count) in enumerate([(1.392,16),(1.661,19),(1.94,21),(2.191,19),(2.406,16),(2.615,12),(2.744,7)]):
            for i in range(count):
                t=(i+.5*(j%2))*tau/count
                if cos(t)>.695 and z<2.26: continue
                patch(dark,surface,t,z+.035*sin(i*7),.067+.017*sin(i*4),.068-.006*j+.01*cos(i*5))
        for s in signs:
            tube(dark,[(s*.389,.839,1.872),(s*.383,.848,1.803),(s*.435,.814,1.715),
                       (s*.466,.795,1.62),(s*.459,.78,1.53),(s*.405,.749,1.445)],
                 [.039,.048,.045,.04,.031,.004])
            for x,z in [(.591,1.621),(.697,1.578),(.625,1.534)]:
                ball(dark,s*x,.602+.216*sqrt(1-((x-.478)/.481)**2-((z-1.604)/.241)**2),z,.032,n=8)

def tail():
    if sheep:
        ball(skin,0,-.604,.534,.196)
        for i in range(6):
            ball(skin,.116*sin(i*tau/6),-.701,.54+.116*cos(i*tau/6),.098,n=10)
    elif deer:
        ball(milk,0,-.536,.551,.156,.151,.217)
        ball(skin,0,-.6,.628,.133,.101,.159)
    else:
        pts=[]
        for i in range(65):
            t=i/64
            pts.append(((.295 if elephant else 1.016)*sin(t*pi/2),-.37-.709*t,
                        .534-.236*sin(pi*t)+(.53 if cat else -.06 if elephant else .177)*t*t))
        radius=.104 if cat else .046 if elephant else .06

        def tail_color(u,v):
            if tiger and int(v*8)%2: return dark
            if cheetah and (v>.85 or ((u*5+int(v*8)*.5)%1-.5)**2+((v*8)%1-.5)**2<.104): return dark
            return skin
        tube(tail_color,pts,radius,32 if cheetah else 12)
        if cat: ball(dark,*pts[-1],radius)
        else:
            c='587991' if elephant else '954525'
            ball(c,*pts[-1],radius*2,radius*2,radius*3,.6)
            x,y,z=pts[-1]
            ball(c,x+.07,y-.042,z+.098,radius,radius,radius*2,.65)

def outfit():
    global group
    base,trim=cloth[kind]
    ball(skin,0,0,.812,.581,.496,.593,n=28)
    if deer or cat:
        ball(milk,0,.321,.745,.373,.204,.412,n=24)
    def body(t,z,off=.011):
        r=sqrt(max(0,1-((z-.812)/.593)**2))+off
        return .581*r*sin(t),.496*r*cos(t),z
    if deer or cheetah:
        for s in signs:
            for a,z in [(.212,.637),(.485,.534),(.783,.649),(1.13,.514),(1.426,.628),(1.77,.495)]:
                patch(milk if deer else dark,body,pi+s*a,z,.092,.044)
    if tiger:
        for s in signs:
            for z in [.493,.627]:
                stripe(dark,body,[(s*(1+i*.124),z+.033*sin(i*.3)) for i in range(17)],
                       [.043*sin(pi*i/16)+.001 for i in range(17)])
    if sheep:
        for i in range(15):
            ball(skin,.404*sin(i*tau/15),.341*cos(i*tau/15),.416,.132,n=12)
    # Rounded hems, then a fitted bodice. The front gap reveals the bib.
    hem=.378 if sheep else .415 if lion or elephant else .727
    gap=.418 if deer or tiger else 0
    def jacket(u,v):
        z=hem+(.015 if v==0 else v*(1.347-hem))
        r=sqrt(1-((z-.812)/.593)**2)+.072
        if sheep: r+=.491*(1-v)**2
        if v==0: r-=.085
        t=gap+(tau-2*gap)*u
        return .586*r*sin(t),.504*r*cos(t),z
    grid(lambda u,v:trim if v<.118 else base,48,20,jacket,not gap)
    if gap:
        for u in [0,1]:
            tube(trim,[jacket(u,i/20) for i in range(1,20)],.022)
    if elephant:
        ball('225983',0,.507,.683,.235,.062,.168)
        ball(trim,0,.558,.742,.216,.024,.067)
    if cheetah or lion:
        tube(gold if lion else milk,[jacket(0,i/20) for i in range(1,19)],.019)
    for s in signs:
        if lion or elephant:
            for z in ([.63,.833] if lion else [.96]):
                ball(gold,.135*s,.543 if z>.7 else .513,z,.048,.031,.048)
        if sheep or deer or elephant:
            ball(milk,s*.171,.459,1.023,.195,.079,.127,s*.42)
        if tiger:
            ball(milk,s*.363,.439,.954,.066,.029,.082,yaw=s*.62)
        group='ArmL' if s<0 else 'ArmR'
        ball(skin,s*.683,.081,.786,.166,.173,.384,-s*.445,n=18)
        ball(base,s*.585,.029,.994,.206,.209,.272,-s*.445)
        ball(trim,s*.655,.056,.864,.202,.206,.069,-s*.445)
        if sheep or deer:
            ball('795044' if deer else 'BB9271',s*.795,.119,.54,.134,.141,.12,-s*.425)
        if cat:
            for j in range(2):
                if tiger:
                    ball(dark,s*(.722+.045*j),.079,.739-.114*j,.17-.017*j,.177-.016*j,.042,-s*.445)
                else:
                    for k in range(5):
                        a=k*1.2+j*.6
                        r=.153-.014*j
                        ball(dark,s*(.707+.052*j+r*.9*sin(a)),.081+r*cos(a),.733-.112*j+r*.43*sin(a),.04,n=8)
        group='Left' if s<0 else 'Right'
        hoof='795044' if deer else 'BB9271' if sheep else skin
        ball(skin,s*.269,0,.302,.197,.202,.217)
        ball(hoof,s*.269,.057,.173,.217,.279,.174,n=20)
        if elephant or lion or cat:
            for i in range(-1,2):
                ball('D6E2ED' if elephant else 'FFDB96',s*.269+i*.094,.302-.026*abs(i),.125,.05,.043,.061,n=10)
        group='Body'
    if sheep or deer:
        for s in signs:
            ball('A72D45' if deer else 'B12C66',s*.113,.56,.954,.113,.061,.092,s*.337)
        ball(gold,0,.601,.952,.066)
    if sheep:
        for j in range(5):
            ball(milk,.062*sin(tau*j/5),.65,.645+.062*cos(tau*j/5),.043,n=10)
        ball(gold,0,.686,.645,.039)
    if cheetah:
        ball(trim,0,.562,.967,.046,.024,.078)
        for i in range(2):
            ball(milk,.316+.079*i,.469-.045*i,.955,.023,.022,.088,.495)
    group='Tail'
    tail()

origins={'Body':(0,0,0),'ArmL':(-.611,-.099,.692),'Left':(-.269,-.057,.173),
         'ArmR':(.611,-.099,.692),'Right':(.269,-.057,.173),'Tail':(0,0,0)}
def bird():
    global group, W, D
    hen = kind == 'hen'
    W,D = (1.04,.85) if hen else (1.085,.89)
    grid(skin,48,32,lambda u,v:head(tau*u,1.93-.91*cos(pi*v)),poles=True)
    if hen:
        for x,z,r in [(-.23,2.88,.18),(0,2.98,.23),(.23,2.86,.16)]:
            ball('E44338',x,0,z,r,.149,r*1.32,x*1.7,n=20)
        for s in signs:
            ball('DC3933',s*.061,.793,1.49,.092,.069,.147,-s*.32)
    else:
        for s in signs:
            ball(skin,s*.084,-.078,2.787,.094,.12,.188,s*.82)
    for s in signs:
        ball(ink,s*.391,D-.052,1.925,.107,.068,.144,n=20,yaw=s*.3)
        ball('FFFFFF',s*.391-.024,D+.01+s*.009,1.98,.032,n=10)
        ball(blush,*head(s*.69,1.737,.01),.14,.044,.07,yaw=s*.69)
    w=.199 if hen else .329
    ball('E27D20',0,D+.093,1.654,w*.88,.203,.086)
    ball('FFAB28',0,D+.098,1.733,w,.236 if hen else .299,.128 if hen else .105,n=24)
    for s in signs:
        ball('C47222',s*.077,D+.201,1.846 if hen else 1.826,.019,.03,.011,n=10)
    ball('FFF9ED',0,0,.811,.581,.496,.593,n=28)
    # Gathered skirt or sailor shirt, with a contrasting hem.
    def coat(u,v):
        t=tau*u
        z=.36+.88*v
        r=sqrt(1-((z-.812)/.593)**2)+.079
        if hen: r+=(.47+.039*cos(t*14))*(1-v)**2
        return .596*r*sin(t),.516*r*cos(t),z
    base='CB4853' if hen else '335C9C'
    grid(lambda u,v:milk if v<.09 or (not hen and .16<v<.21) else base,56,24,coat)
    ball(milk,0,0,1.104,.633,.548,.105)
    for s in signs:
        ball(milk,s*.168,.501,.976,.203,.069,.122,s*.52)
        ball('FFC541' if hen else 'ED4C3C',s*.101,.571,.905,.124,.074,.093,s*.29)
    ball(gold,0,.625,.9,.068)
    if hen:
        for i in range(12):
            t=tau*i/12
            ball('FFF4D9',*coat(i/12,.25),.045,.045,.048,n=10)
    for s in signs:
        group='ArmL' if s<0 else 'ArmR'
        ball('FFF7E2',s*.698,.063,.827,.193,.248,.359,-s*.39,n=20)
        for j in range(3):
            ball('FFF7E2' if hen else 'FFEAC3',s*(.772+.04*j),.184-.117*j,.663,.094,.108,.193,-s*.3)
        group='Left' if s<0 else 'Right'
        ball('F69426',s*.269,0,.279,.119,.124,.187)
        ball('FF9824',s*.269,.079,.129,.225,.312,.128,n=20)
        for j in range(-1,2):
            ball('FF9824',s*.269+.12*j,.293-.031*abs(j),.099,.099,.154,.081,yaw=j*.35)
    group='Tail'
    for j in range(-1,2):
        ball('FFF2DC',j*.127,-.656,.727,.123,.319,.223 if hen else .146,j*.47,yaw=-j*.34)

def select_part(name):
    global group
    group=name

birds = 'birds' in sys.argv
batch=dict(hen='FFFBF3',duck='FFFEF6') if birds else fur
if 'animals4' in sys.argv:
    sys.path.insert(0,str(root/'tools'))
    import animals4
    batch={'gibbon':animals4.coats['gibbon']} if 'gibbon' in sys.argv else animals4.coats
for kind,skin in batch.items():
    sheep,deer,tiger,lion,elephant,cheetah=[kind==k for k in fur]
    cat=tiger or cheetah
    dark='613529' if tiger else '41272A'
    pivots=origins.copy()
    if kind=='gibbon':
        del pivots['Tail']
        pivots['Bag']=(0,0,0)
    parts={k:([],[],[]) for k in pivots}
    group='Body'
    if 'animals4' in sys.argv:
        animals4.build(kind,select_part,grid,ball,tube,patch)
    elif birds:
        bird()
    else:
        face()
        crown()
        markings()
        outfit()
    for name,(verts,faces,colors) in parts.items():
        me=b.data.meshes.new(name)
        origin=Vector(pivots[name])
        me.from_pydata([Vector(v)-origin for v in verts],[],faces)
        mats=list(dict.fromkeys(colors))
        for c in mats: me.materials.append(material(c))
        me.polygons.foreach_set('material_index',[mats.index(c) for c in colors])
        me.shade_smooth()
        me.update()
        obj=b.data.objects.new(name,me)
        obj.location=origin
        b.context.collection.objects.link(obj)
    file=folder/(kind+'.glb')
    b.ops.export_scene.gltf(filepath=str(file),export_format='GLB',export_animations=False,export_texcoords=False)
    data=file.read_bytes()
    g=json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
    assert [o['name'] for o in g['nodes']]==list(parts)
    print('CHECK',kind,len(data),sum(len(f) for v,f,c in parts.values()))
    for o in list(b.data.objects): b.data.objects.remove(o,do_unlink=True)

if 'preview' in sys.argv:
    scene=b.context.scene
    for i,k in enumerate([*fur,'cat']):
        b.ops.import_scene.gltf(filepath=str(folder/(k+'.glb')))
        for o in list(b.context.selected_objects):
            for j,angle in enumerate([0,-pi/2,pi]):
                copy=o.copy()
                copy.rotation_mode="XYZ"
                copy.rotation_euler.z=angle
                copy.location=copy.rotation_euler.to_matrix()@o.location+Vector(((i-3)*3.41,0,3.63*(1-j)))
                scene.collection.objects.link(copy)
            b.data.objects.remove(o,do_unlink=True)
    b.ops.object.camera_add(location=(0,-45,4.94))
    cam=b.context.object
    cam.rotation_euler=(Vector((0,0,1.69))-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.type='ORTHO'
    cam.data.ortho_scale=23.95
    scene.camera=cam
    scene.world=b.data.worlds.new('studio')
    scene.world.use_nodes=True
    scene.world.node_tree.nodes.get("Background").inputs[0].default_value=(.57,.594,.645,1)
    b.ops.object.light_add(type='SUN',location=(-4,-5,7))
    sun=b.context.object
    sun.rotation_euler=(-sun.location).to_track_quat('-Z','Y').to_euler()
    sun.data.energy=1.55
    sun.data.angle=.44
    scene.render.engine='CYCLES'
    scene.cycles.samples=4
    scene.cycles.max_bounces=2
    scene.cycles.use_denoising=True
    scene.view_settings.view_transform='Standard'
    scene.render.resolution_x=2100
    scene.render.resolution_y=990
    scene.render.filepath=str(root/'outputs/guests.png')
    b.ops.render.render(write_still=True)



