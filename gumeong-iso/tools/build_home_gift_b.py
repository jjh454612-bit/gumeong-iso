"""일주일 개근 선물. blender -b -P tools/build_home_gift_b.py -- render"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import home_kit as H
from home_kit import *

MINT = mat('82C6AF')
IVORY = mat('FFF0D5')
HONEY = mat('FFB13F')
TOAST = mat('B5784C')
INK = mat('49302B', GLOSS)
SEA = mat('324F60')
ROSE = mat('F59D91')
SUN = mat('FFCE65')


def angles(n):
    return [2*pi*i/n for i in range(n)]


def oval(x, y, z, w, d, h, color, n=12, rings=6, lean=0, tilt=0):
    with at(x, y, z, lean=lean, tilt=tilt):
        skin([[(w*sin(t)*cos(a), d*sin(t)*sin(a), h*cos(t)) for a in angles(n)]
              for t in [pi*(i+.22)/(rings+.44) for i in range(rings+1)]], color)


def plaque(outline, color, layers, cx=0, cz=0):
    """정면 윤곽에 두께와 둥근 테를 준다."""
    skin([[(cx+(x-cx)*sx, y, cz+(z-cz)*sz) for x,z in outline]
          for y,sx,sz in layers], color)


def trim_bottom():
    bm.normal_update()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(abs(v.co.z)<1e-6 for v in f.verts)], context='FACES')


def center(width,depth):
    for k in (0,1):
        values = [v.co[k] for v in bm.verts]
        shift = (min(values)+max(values))/2
        scale = (width,depth)[k]/(max(values)-min(values))
        for v in bm.verts:
            v.co[k] = (v.co[k]-shift)*scale


@item(4000)
def lamp_giraffe():
    disc(.58,.17,TOAST,e=.045,seg=20)
    disc(.505,.14,IVORY,z=.13,e=.05,seg=20)
    disc(.078,.065,TOAST,.28,-.17,.263,.02,9)
    with at(turn=60):
        path = flow([(.16,.22,.202),(.22,.92,.174),(.235,1.75,.149),
                     (.15,2.46,.151),(-.10,2.9,.156),(-.49,3.08,.17)],3)
        tube([(0,y,z) for y,z,r in path],[r for y,z,r in path],SUN,14)
        for i in (7,8,9,10,11,12,13):
            y,z,r = path[i]
            dy,dz,_ = Vector(path[i+1])-Vector(path[i-1])
            ang = atan2(-dy,dz)
            oval(0,y+r*cos(ang),z+r*sin(ang),.086,.09,.148,TOAST,8,3,tilt=ang*180/pi)
        for i,deg,r in [(1,320,.14),(2,85,.083),(3,214,.128),(4,12,.17),(5,147,.13),
                        (6,282,.132),(7,78,.132),(8,200,.09),(9,330,.113),(10,112,.104)]:
            # 얼룩의 가로 단면을 목 둘레에 감아 실루엣을 유지한다.
            y,z,radius = path[i]
            dy,dz,dr = Vector(path[i+1])-Vector(path[i-1])
            length = sqrt(dy*dy+dz*dz)
            rows = []
            for t in (-.98,-.68,0,.68,.98):
                u = r*t/length
                row = []
                for j in (-2,-1,0,1,2):
                    a = radians(deg)+.48*j*sqrt(1-t*t)*r/radius
                    q = radius+u*dr+.009
                    row.append((q*sin(a),y+dy*u-q*cos(a)*dz/length,z+dz*u+q*cos(a)*dy/length))
                row.append((0,y+dy*u,z+dz*u))
                rows.append(row)
            skin(rows,TOAST)
        oval(0,-.494,3.07,.254,.287,.237,SUN,14,6)
        for s in (-1,1):
            tube([(s*.10,-.43,3.19),(s*.174,-.399,3.446)],.046,SUN,8)
            ball(.084,TOAST,s*.174,-.399,3.446,10)
            oval(s*.29,-.45,3.208,.192,.081,.099,SUN,10,4,lean=-s*30)
            oval(s*.307,-.499,3.222,.137,.045,.067,TOAST,8,3,lean=-s*30)
            oval(s*.211,-.612,3.135,.061,.049,.068,INK,10,4)
        # 갓 안쪽까지 두께를 주고 아래로 기울인다.
        with at(0,-.662,3.045,tilt=-32):
            lathe([(.113,.044),(.24,.013),(.341,-.047),(.425,-.144),(.48,-.268),
                   (.49,-.379),(.439,-.379),(.413,-.255),(.332,-.147),(.19,-.084)],MINT,20)
            skin([[(r*cos(a),r*sin(a),z) for a in angles(20)] for r,z in [(.438,-.346),(.484,-.339),(.501,-.364),(.501,-.419),
                   (.482,-.439),(.437,-.434),(.423,-.411),(.423,-.37)]],IVORY,False,True)
            disc(.113,.202,IVORY,z=-.229,e=.018,seg=10)
            ball(.218,GLOW,0,0,-.345,12)
    center(1.7,1.3)
    trim_bottom()


def mirrored(half, steps=3):
    return smooth(half+[(-x,z) for x,z in half[-2:0:-1]],steps)


@item(5000)
def fridge_penguin():
    shell = mirrored([(0,.154),(.54,.17),(.78,.243),(.875,.53),(.89,1.84),
                      (.88,3.03),(.802,3.36),(.62,3.568),(.34,3.673),(0,3.705)])
    plaque(shell,MINT,[(.894,.78,.89),(.87,.89,.95),(.801,.97,.988),(.69,1,1),
                        (-.48,1,1),(-.61,.965,.986),(-.65,.89,.956)],cz=1.93)
    for top in (False,True):
        outline = (mirrored([(0,2.04),(.66,2.04),(.835,2.055),(.865,2.36),(.855,3.04),
                             (.778,3.345),(.59,3.548),(.32,3.64),(0,3.67)])
                   if top else mirrored([(0,.18),(.54,.195),(.75,.26),(.85,.57),
                                         (.865,1.72),(.835,1.996),(.66,2.005),(0,2.005)]))
        plaque(outline,SEA,[(-.535,.96,.96),(-.58,1,1),(-.676,1,1),(-.762,.97,.978),
                            (-.814,.91,.92),(-.828,.84,.86)],cz=2.855 if top else 1.096)
    belly = mirrored([(0,.346),(.46,.36),(.646,.447),(.699,.65),(.7,1.81),
                      (.68,1.951),(.55,1.96),(0,1.96)])
    plaque(belly,IVORY,[(-.72,1,1),(-.808,1,1),(-.845,.968,.973),(-.854,.916,.93)],cz=1.15)
    bib = mirrored([(0,2.093),(.56,2.093),(.69,2.128),(.702,2.58),(.65,2.921),
                    (.53,3.079),(.35,3.104),(.177,3.031),(.067,2.857),(0,2.682)])
    plaque(bib,IVORY,[(-.73,1,1),(-.82,1,1),(-.856,.961,.972),(-.868,.91,.914)],cz=2.52)
    for s in (-1,1):
        oval(s*.358,-.87,2.713,.077,.048,.126,INK,12)
        oval(s*.512,-.864,2.505,.119,.041,.074,ROSE,12,5)
        oval(s*.958,-.212,1.55,.146,.373,.731,SEA,14,7,lean=-s*20,tilt=-32)
        oval(s*.487,-.462,.144,.271,.3,.144,HONEY,10,4)
        for i in (-1,0,1):
            oval(s*.487+.149*i,-.697+.05*abs(i),.104*cos(pi*.22/4.44),.102,.163,.104,HONEY,10,4)
        box(.26,.29,.24,SEA,.095,.055,x=s*.55,y=.56,seg=1)
    oval(0,-.898,2.55,.219,.177,.133,HONEY,14,5,tilt=9)
    tube(flow([(-.5,-.825,1.729),(-.5,-.967,1.689),(-.5,-.986,1.46),
               (-.5,-.964,1.202),(-.5,-.825,1.165)],3),.076,MINT,10)
    center(2.1,1.8)
    trim_bottom()

@item(5000)
def clock_owl():
    body = mirrored([(0,.069),(.36,.11),(.591,.27),(.677,.596),(.645,1.039),
                     (.681,1.49),(.588,1.76),(.328,1.948),(0,2.01)])
    plaque(body,IVORY,[(0,.94,.954),(-.045,1,1),(-.226,1,1),(-.324,.96,.98),
                       (-.395,.833,.9),(-.421,.7,.8)],cz=1.08)
    for s in (-1,1):
        for x in (.205,.298,.391):
            oval(s*x,-.254,.104*cos(pi*.22/4.44),.058,.109,.104,HONEY,10,4)
        for upper in (False,True):
            feather = smooth([(.53,1.062),(.633,1.187),(.761,1.042),(.847,.73),
                              (.819,.559),(.76,.628),(.727,.5),(.651,.562),
                              (.606,.495),(.528,.628)],3)
            shape = [(s*(x-(.012 if upper else 0)), z if upper else z*.91-.165) for x,z in feather]
            y = -.354 if upper else -.292
            plaque(shape,TOAST if upper else MINT,[(y+.23,.87,.86),(y+.12,1,1),
                   (y+.04,.98,.986),(y,.78,.83)],s*.68,.84 if upper else .59)
        oval(s*.288,-.408,1.49,.316,.107,.284,IVORY,14,6)
        oval(s*.255,-.511,1.53,.079,.049,.098,INK,12,6)
        oval(s*.428,-.485,1.398,.085,.047,.05,ROSE,12,5)
        brow = smooth([(-.026,1.666),(.137,1.816),(.409,1.899),(.601,2.086),
                       (.613,1.944),(.58,1.88),(.664,1.916),(.612,1.802),
                       (.496,1.754),(.225,1.741),(.021,1.589)],3)
        plaque([(s*x,z) for x,z in brow],MINT,[(-.275,.78,.76),(-.399,1,1),
               (-.482,.98,.96),(-.514,.83,.77)],.32*s,1.812)
    oval(0,-.518,1.382,.094,.129,.13,HONEY,12,5,tilt=20)
    with at(0,-.43,.694,tilt=90):
        lathe([(.543,-.101),(.543,.034)],IVORY,32)
        rim = [(.524,-.126),(.594,-.115),(.601,.035),(.592,.074),
               (.567,.089),(.535,.084),(.516,.063),(.516,.016)]
        skin([[(r*cos(a),r*sin(a),z) for a in angles(32)] for r,z in rim],MINT,False,True)
        for i in range(12):
            with at(turn=i*30):
                h = .118 if i%3==0 else .078
                tube([(0,.458-h,.044),(0,.458,.044)],.022 if i%3==0 else .016,INK,7)
        for angle,length,z in [(55,.282,.057),(-60,.344,.088)]:
            with at(turn=angle):
                tube([(0,0,z),(0,length-.015,z),(0,length,z)], [.034,.034,.023],INK,8)
        disc(.061,.122,TOAST,z=.028,e=.019,seg=14)


def fabric(points, color, layers, x=0, y=0):
    skin([[(x+u*s,y+v*s,z) for u,v in points] for s,z in layers],color)


@item(2000)
def rug_paw():
    outline = mirrored([(0,-1.87),(.834,-2),(1.416,-1.84),(1.726,-1.409),
                        (1.787,-.948),(2.16,-.55),(2.398,.024),(2.282,.641),
                        (1.876,.973),(1.519,1.093),(1.35,1.574),(.989,1.934),
                        (.469,1.967),(0,1.77)],3)
    outline = [(x*2.4/max(p[0] for p in outline),y*2/max(p[1] for p in outline)) for x,y in outline]
    fabric(outline,IVORY,[(.985,0),(1,.008),(.989,.016),
                          (.997,.02),(.989,.026),(.953,.029)])
    piping = mat('E5C79F', MATTE)
    for f in bm.faces:
        if min(v.co.z for v in f.verts) > .019 and len(f.verts)==4:
            f.material_index = piping
    # 타원과 중앙 패드의 윗면은 바탕보다 0.020 높다.
    layers = [(.977,.021),(1,.041),(.929,.049)]
    pad = mirrored([(0,-.512),(.617,-.705),(1.077,-.651),(1.313,-.373),
                    (1.27,.007),(.915,.315),(.493,.736),(0,.853)],3)
    fabric(pad,MINT,layers,y=-.961)
    for s in (-1,1):
        for outer in (False,True):
            a = -s*(.47 if outer else .19)
            w,h = (.411,.567) if outer else (.428,.598)
            toe = [(w*cos(t)*cos(a)-h*sin(t)*sin(a),w*cos(t)*sin(a)+h*sin(t)*cos(a)) for t in angles(22)]
            fabric(toe,MINT if s<0 and not outer else WOOD,layers,s*(1.598 if outer else .588),.253 if outer else 1.026)
    center(4.8,4)
    trim_bottom()


def views():
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 5
    scene.cycles.use_denoising = True
    scene.render.resolution_x,scene.render.resolution_y = 1520,460
    scene.view_settings.view_transform = 'Standard'
    scene.world = bpy.data.worlds.new('studio')
    if not scene.world.use_nodes:
        scene.world.use_nodes = True
    bg = next(n for n in scene.world.node_tree.nodes if n.type=='BACKGROUND')
    bg.inputs[0].default_value = (.56,.591,.644,1)
    bg.inputs[1].default_value = .85
    sun = bpy.data.objects.new('sun',bpy.data.lights.new('sun','SUN'))
    scene.collection.objects.link(sun)
    sun.data.energy,sun.data.angle = 2.64,.41
    sun.rotation_euler = (radians(42),radians(-22),0)
    cam = scene.camera = bpy.data.objects.new('camera',bpy.data.cameras.new('camera'))
    scene.collection.objects.link(cam)
    cam.data.type,cam.data.ortho_scale = 'ORTHO',16
    cam.location = (0,-25,0)
    cam.rotation_euler = (pi/2,0,0)
    for label,az,el in [('front',0,0),('iso',39,32),('back',180,0)]:
        for i,(parts,lo,hi) in enumerate(H._made):
            mid = (Vector(lo)+Vector(hi))/2
            rot = Matrix.Rotation(radians(el),4,'X') @ Matrix.Rotation(radians(-az),4,'Z')
            scale = 3.84/max(hi[j]-lo[j] for j in range(3))
            for obj in parts:
                obj.matrix_world = Matrix.Translation((4*i-6,0,0)) @ rot @ Matrix.Scale(scale,4) @ Matrix.Translation(-mid)
        scene.render.filepath = str(root/('.godot/home_gift_b_'+label+'.png'))
        bpy.ops.render.render(write_still=True)


preview = 'render' in sys.argv
if preview:
    sys.argv.remove('render')
run()
if preview:
    views()







