"""포근한 집 가구. blender -b -P tools/build_home_cozy_a.py -- views"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import home_kit as H
from home_kit import *

S = (-1, 1)
red = mat('DD5547')
honey = mat('FFCA55')
pine = mat('44794C', MATTE)
oak = mat('AE7043', MATTE)
ivory = mat('FFE5BB', MATTE)


def angles(n):
    return [2*pi*i/n for i in range(n)]


def oval(x,y,z,a,b,c,m,n=12,k=6):
    skin([[(x+a*sin(u)*cos(t),y+b*sin(u)*sin(t),z-c*cos(u)) for t in angles(n)]
          for u in (pi*i/k for i in range(k+1))],m)


def finish(w,d,h):
    for i,size in enumerate((w,d,h)):
        values = [v.co[i] for v in bm.verts]
        offset = min(values) if i==2 else (min(values)+max(values))/2
        for v in bm.verts:
            v.co[i] = (v.co[i]-offset)*size/(max(values)-min(values))
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if all(v.co.z<1e-5 for v in f.verts)],context='FACES')


@item(4500)
def teddy_big():
    fur = mat('D59861',MATTE)
    ear = mat('B77548',MATTE)
    dark = mat('492318')
    oval(0,.17,.81,.83,.74,.86,fur,18,10)
    oval(0,.04,2.06,.91,.81,.81,fur,24,14)
    oval(0,-.72,1.91,.396,.205,.305,ivory,18,10)
    oval(0,-.917,2.018,.126,.064,.078,dark)
    tube([(0,-.93,2),(0,-.931,1.833)],.015,dark,6)
    for s in S:
        oval(s*.676,.09,2.608,.359,.216,.35,fur,14,7)
        oval(s*.69,-.092,2.608,.192,.082,.194,ear,12,6)
        oval(s*.324,-.721,2.195,.084,.066,.095,dark)
        oval(s*.324-.019,-.78,2.224,.021,.016,.021,WHITE,8,4)
        tube([(s*x,y,z) for x,y,z in [(0,-.93,1.84),(.047,-.92,1.803),(.10,-.91,1.80),
                                       (.149,-.898,1.824),(.164,-.898,1.866)]],.015,dark,6)
        with at(s*.905,.025,1.01,tilt=-22,lean=-s*32):
            oval(0,0,0,.306,.345,.633,fur,14,8)
        with at(s*.645,-.462,.394,turn=s*15):
            oval(0,0,0,.404,.677,.398,fur,14,7)
            with at(0,-.464,.026,tilt=-12):
                oval(0,0,0,.432,.31,.468,fur,14,8)
                oval(0,-.253,0,.291,.102,.343,ivory,14,7)
        with at(0,-.61,1.417,lean=-s*21):
            loft([(-.568,.212,.069,.03,s*.044,-.176),(-.31,.18,.08,.036,s*.04,-.135),
                  (0,.115,.09,.04,0,0)],red,1)
        with at(0,-.683,1.423,lean=s*90):
            loft([(0,.109,.088,.04),(.30,.317,.18,.078),(.411,.343,.178,.075),
                  (.443,.274,.126,.06)],red,2)
    oval(0,-.713,1.423,.126,.119,.132,red)
    finish(2.6,2.4,2.9)


@item(4500)
def xmas_tree():
    blue = mat('55A7CB',GLOSS)
    fresh = mat('629650',MATTE)
    lathe([(.345,0),(.389,.039),(.45,.345),(.493,.37),(.493,.515),(.464,.54)],oak,20)
    lathe([(.203,.5),(.203,1.21)],oak,12)
    for j,(z,r,count) in enumerate([(.751,1.22,12),(1.369,1.035,10),(1.974,.838,8),(2.565,.624,6)]):
        # 하단 잎끝은 아래로 처지고 골은 안쪽으로 들어간다.
        rows = []
        for a,h,f in [(.918,-.011,1),(1,.045,1),(.857,.211,.67),
                      (.49,.566,.21),(.085,1.057,0)]:
            rows.append([(r*(a-.133*f*l)*cos(t),r*(a-.133*f*l)*sin(t),z+h+.166*f*l)
                         for base in angles(count) for dt in (-.31,-.115,.115,.31,.5)
                         for t in [base+(dt-j*.5)*2*pi/count] for l in [.5-.5*cos(2*pi*dt)]])
        skin(rows,[pine,fresh][j%2])
        def point(t,extra=0):
            drop = .062*cos(3*t+.7*j)
            l = .5-.5*cos(count*t+j*pi)
            u = (.144-drop-.166*.67*l)/(.355-.166*.46*l)
            radius = r*(.857-.367*u-.133*l*(.67-.46*u))+.018+extra
            return (radius*cos(t),radius*sin(t),z+.355-drop)
        tube([point(t) for t in angles(24)],.017,oak,4,True)
        for i,t in enumerate(angles(12-2*j)):
            x,y,h = point(t+.13*j,.008)
            oval(x,y,h,.057,.057,.072,GLOW,6,3)
        if j<3:
            for i,t in enumerate(angles(6-j)):
                t += pi/(12-2*j)+.13*j
                x,y,h = point(t,-.011)
                oval(x,y,h+.051,.118,.118,.126,[red,honey,blue][(i+2*j)%3],8,4)
    with at(0,0,3.719,turn=15):
        edge = [(sin(t)*r,cos(t)*r) for i,t in enumerate(angles(10)) for r in [.362 if i%2==0 else .19]]
        skin([[(x*k,y,z*k) for x,z in edge] for y,k in [(-.155,0),(-.039,1),(.039,1),(.155,0)]],honey)
        for f in list(bm.faces)[-32:]: f.smooth=False
    finish(2.4,2.4,4)


def band(w,h,m):
    profile = [(w/2-.075,.006),(w/2+.006,.006),(w/2+.006,h-.245),
               (w/2+.046,h-.205),(w/2+.046,h+.036),(-w/2-.046,h+.036),
               (-w/2-.046,h-.205),(-w/2-.006,h-.245),(-w/2-.006,.006),
               (-w/2+.075,.006),(-w/2+.075,h-.053),(w/2-.075,h-.053)]
    skin([[(x,y,z) for x,z in profile] for y in (-.086,.086)],m)


def present(x,y,w,h,m,ribbon):
    with at(x,y):
        for W,z,Ht in [(w-.06,0,h-.183),(w+.02,h-.215,.215)]:
            loft([(z,W-.035,W-.035,.023),(z+.02,W,W,.04),
                  (z+Ht-.02,W,W,.04),(z+Ht,W-.035,W-.035,.023)],m,1)
        band(w,h,ribbon)
        with at(turn=90):
            band(w,h+.037,ribbon)
        with at(z=h+.078,turn=13,size=w):
            for s in S:
                path = [(0,0),(.17,.224),(.27,.282),(.34,.258),(.398,.131),(.36,.063),
                        (.234,.026),(.04,-.023)]
                skin([[(s*(.219+(a-.219)*k),b,.121+(c-.121)*k) for a,c in path]
                      for k,b in [(1,-.101),(1,.101),(.673,.101),(.673,-.101)]],ribbon,closed=True)
            oval(0,0,.046,.123,.133,.125,ribbon,10,5)
        for s in S:
            with at(z=h,turn=37*s):
                tail=[(-.048,-.077),(.048,-.077),(.093,-.55),(0,-.466),(-.093,-.55)]
                skin([[(a,w*b,z+.049+.072*(1+b/.55)) for a,b in tail]
                      for z in (-.041,0)],ribbon)
        for a,b in [(-.308,.227),(.271,.374),(-.208,.593),(.32,.913)]:
            oval(w*a,-w/2+(.03 if b<.8 else -.01),h*b,.042,.035,.042,ivory,7,3)
        for s in S:
            oval(s*w*.351,-w*.153,h,.043,.043,.035,ivory,7,3)


@item(3000)
def gift_boxes():
    green = mat('95B776')
    present(-.294,.508,.987,1.493,mat('F4D6A5'),red)
    present(.705,.255,.816,.85,honey,pine)
    present(-.81,-.547,.838,.852,red,honey)
    present(.182,-.671,.642,.635,green,honey)
    finish(2.4,1.8,1.8)





@item(2500)
def moon_lamp():
    import random
    rng = random.Random(305)
    moon = mat('FFE1A4',LIT)
    shade = mat('F0CD90',LIT)
    K._bsdf(K._order[moon]).inputs['Emission Strength'].default_value=.39
    K._bsdf(K._order[shade]).inputs['Emission Strength'].default_value=.32
    with at(turn=45):
        cross = [(x,y) for t in angles(4) for a,b in [(.573,-.068),(.573,.068),(.068,.068)]
                 for x,y in [(a*cos(t)-b*sin(t),a*sin(t)+b*cos(t))]]
        skin([[(x,y,z) for x,y in cross] for z in (0,.145)],WOOD)
    for t in (45,-45):
        with at(turn=t):
            for s in S:
                with at(.486*s,0,.048,lean=s*5):
                    box(.137,.126,.502,WOOD,.025,.02,seg=1)
    # 구의 삼각형 자체에 달 바다를 표시해 겹치는 면을 만들지 않는다.
    points = [Vector((sin(a)*cos(t),sin(a)*sin(t),cos(a))) for j in range(1,21)
              for a in [j*pi/21] for t in angles(40)]
    points.extend([Vector((0,0,s)) for s in S])
    spots = {}
    for turn,tilt,r in [(-48,11,.197),(-24,24,.094),(-12,9,.046),(22,28,.13),
                        (41,18,.108),(63,10,.063),(14,-7,.075),(-41,-20,.103),
                        (-19,-26,.043),(105,36,.177),(87,-22,.126),(143,6,.086),
                        (187,33,.182),(208,14,.083),(174,-12,.128),(236,-6,.16),
                        (214,-25,.076),(20,69,.102)]:
        rot = Matrix.Rotation(radians(turn),3,'Z') @ Matrix.Rotation(-radians(tilt),3,'X')
        center = rot @ Vector((0,-1,0))
        points = [p for p in points if (p-center).length>r*1.55]
        for t in angles(12):
            a = r*rng.uniform(.7,1.18)
            x,z = a*cos(t),a*.88*sin(t)
            edge = rot @ Vector((x,-sqrt(.49-x*x-z*z),z))
            spots[bm.verts.new(edge+Vector((0,0,1)))] = turn
        spots[bm.verts.new(center*.7+Vector((0,0,1)))] = turn
    globe = list(spots)+[bm.verts.new(p*.7+Vector((0,0,1))) for p in points]
    bmesh.ops.convex_hull(bm,input=globe)
    for f in {f for v in globe for f in v.link_faces}:
        f.smooth=True
        f.material_index=shade if all(v in spots for v in f.verts) and len({spots[v] for v in f.verts})==1 else moon
    finish(1.4,1.4,1.7)


@item(2500)
def beanbag():
    cloth = mat('FFCB68',MATTE)
    thread = mat('DA994B',MATTE)
    rows = []
    # 아래에서 등받이를 넘어 움푹한 좌석 중심으로 돌아오는 단면
    profile = [(.74,0,0),(.88,.038,0),(.97,.168,0),(1,.334,.05),(1,.51,.19),
               (.979,.65,.36),(.928,.741,.54),(.878,.78,.64),(.85,.798,.666),
               (.837,.787,.676),(.824,.803,.68),(.764,.828,.681),(.68,.819,.622),
               (.596,.782,.491),(.53,.708,.342),(.468,.595,.18),(.414,.53,.094),
               (.351,.499,.054),(.235,.48,.018),(.117,.475,0),(0,.471,0)]
    for i,(r,z,lift) in enumerate(profile):
        row=[]
        for j,t in enumerate(angles(48)):
            if j%8==1: t+=.106
            u = (sin(t)+1)/2
            wrinkle = sin(6*t+.21*i)*.014+cos(9*t-.26*i)*.011
            seam = .015 if j%8 in (1,2) else 0
            f = r*(1+wrinkle-seam)
            row.append((1.15*f*cos(t),1.09*f*sin(t)-.19*(1-r),
                        z+lift*u*u+min(z,1)*r*(wrinkle-seam)))
        rows.append(row)
    skin(rows,cloth)
    for j,f in enumerate(bm.faces):
        if j//48 == 8 or (j<48*14 and j%8==2):
            f.material_index=thread
    finish(2.3,2.2,1.5)



@item(3500)
def tent_tipi():
    canvas = mat('FAE4C3',MATTE)
    trim = mat('DAAA70',MATTE)
    peach = mat('E69C79',MATTE)
    mint = mat('8BBCAF',MATTE)
    def width(z):
        return 1.51-.426*z
    def wall(x,z,d=0):
        return (x,-width(z)-d,z)
    def panel(points,m,d=.032,thick=.074):
        skin([[wall(x,z,v) for x,z in points] for v in (d-thick,d)],m)
    def strip(z,Z,m,d):
        panel([(-width(z),z),(width(z),z),(width(Z),Z),(-width(Z),Z)],m,d,d+.042 if d<.04 else d+.007)

    box(3.012,3.012,.112,canvas,.085,.028)
    for t in (0,90,180,270):
        with at(turn=t):
            if t==90:
                # 창을 둘러싼 천의 바깥 면과 안쪽 면을 연결
                outlines = [[(-1.48,.073),(1.48,.073),(.185,3.11),(-.185,3.11)],
                            [(-.38,1.15),(.38,1.15),(.38,1.82),(-.38,1.82)]]
                skin([[wall(x,z,d) for x,z in outlines[k]]
                      for k,d in [(0,-.042),(0,.032),(1,.032),(1,-.042)]],canvas,closed=True)
                framepts = [wall(x,z+1.485,.06) for x,z in rr(.82,.743,.104,3)]
                tube(framepts,.078,trim,8,True)
                tube([wall(0,1.12,.044),wall(0,1.84,.044)],.043,trim,8)
                tube([wall(-.4,1.482,.044),wall(.4,1.482,.044)],.043,trim,8)
                with at(*wall(0,1.949,.128),lean=90):
                    lathe([(.083,-.52),(.108,-.495),(.108,.495),(.083,.52)],trim,12)
                    for s in S:
                        lathe([(.119,s*.277),(.119,s*.352)],oak,10)
            elif t:
                strip(.073,3.112,canvas,.032)
            else:
                strip(2.113,3.112,LINEN,.032)
                for s in S:
                    folds=[]
                    for z,gap,amp in [(.079,.794,.087),(.241,.808,.092),(.66,.886,.063),
                                      (.925,.878,.021),(1.09,.707,.057),(1.378,.456,.087),
                                      (1.751,.151,.066),(2.147,-.053,.027)]:
                        def pleat(j,d):
                            u=j/12
                            x=gap+u*(width(z)-gap)
                            return wall(s*x,z,.048+amp*(1+cos(5*pi*u))*(1-u*.63)+d)
                        folds.append([pleat(j,0) for j in range(13)]+[pleat(j,-.079) for j in range(12,-1,-1)])
                    skin(folds,LINEN)
                    with at(*wall(s*1.003,.923,.071),tilt=-23,lean=s*13):
                        box(.366,.217,.112,oak,.078,.023,seg=2)
                        tube([(0,-.074,0),(.032*s,-.128,-.178),(.046*s,-.137,-.417)],
                             [.032,.025,.048],trim,7)
                for i in range(5):
                    x=(i-2)*.239
                    panel([(x-.115,2.165),(x+.115,2.165),(x,1.97)],trim,.177,.164)
            strip(2.144,2.231,trim,.115)
            strip(2.274,2.316,trim,.069)
            strip(2.961,3.081,trim,.069)
            tube([(1.537,-1.537,.033),(.016,-.016,3.542),(-.306,.306,3.97)],.067,oak,10)
    lathe([(.311,3.026),(.174,3.268),(.09,3.444)],canvas,12)
    for i in range(3):
        lathe([(.281-i*.036,3.132+i*.071),(.293-i*.036,3.172+i*.071),
               (.262-i*.036,3.216+i*.071)],oak,14)
    for x,y,turn,m,size,tilt in [(-.62,-.239,-19,BUTTER,.94,19),(.035,.513,12,peach,1.08,31),
                                 (.603,-.71,16,mint,.838,0)]:
        with at(x,y,.105+abs(sin(radians(tilt)))*.36,turn=turn,tilt=tilt,size=size):
            loft([(-.034,.61,.55,.17),(.027,.836,.743,.136),(.126,.906,.817,.142),
                  (.21,.828,.746,.171),(.282,.614,.545,.204),(.318,.299,.26,.116)],m,3)
    finish(3.2,3.2,4)


def views():
    scene.render.engine='CYCLES'
    scene.cycles.samples,scene.cycles.use_denoising=5,True
    scene.render.resolution_x,scene.render.resolution_y=1320,880
    scene.view_settings.view_transform='Standard'
    world=scene.world=bpy.data.worlds.new('preview')
    world.use_nodes=True
    bg=next(n for n in world.node_tree.nodes if n.type=='BACKGROUND')
    bg.inputs[0].default_value=(.87,.902,.94,1)
    bg.inputs[1].default_value=.78
    cam=scene.camera=bpy.data.objects.new('cam',bpy.data.cameras.new('cam'))
    scene.collection.objects.link(cam)
    cam.data.type,cam.data.ortho_scale='ORTHO',12
    for name,v in [('front',(0,-1,0)),('iso',(.78,-1,.653)),('back',(0,1,0))]:
        q=(-Vector(v)).to_track_quat('-Z','Y')
        cam.location,cam.rotation_euler=q@Vector((0,0,25)),q.to_euler()
        for i,(parts,lo,hi) in enumerate(H._made):
            for obj in parts:
                obj.scale=((2.74 if i==5 else 3.07)/max(b-a for a,b in zip(lo,hi)),)*3
                obj.location=q@Vector(((i%3-1)*4,2-4*(i//3),0))-(Vector(lo)+Vector(hi))*.5*obj.scale.x
        scene.render.filepath=str(root/'.godot'/('home_cozy_a_'+name+'.png'))
        bpy.ops.render.render(write_still=True)


preview='views' in sys.argv
if preview: sys.argv.remove('views')
run()
if preview: views()








