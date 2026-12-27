"""단골 선물 1. blender -b -P tools/build_home_regular_a.py -- render"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import home_kit as H
from home_kit import *

S = (-1, 1)
milk = mat('FFF0D2', MATTE)
pink = mat('F69887', MATTE)
ink = mat('512C22')
tan = mat('D89252')
toast = mat('A46236')
mint = mat('81C6A6')
lime = mat('89B943')
orange = mat('FF8936')
sunny = mat('FFBE26')


def angles(n):
    return [2*pi*i/n for i in range(n)]


def puff(x, y, z, a, b, c, color, n=9, rings=4, lean=0):
    with at(x,y,z,lean=lean):
        skin([[(a*cos(t)*sin(u), b*sin(t)*sin(u), -c*cos(u)) for t in angles(n)]
              for u in (pi*j/rings for j in range(rings+1))], color)


def finish_floor(width=None,depth=None,height=None):
    for i in (0,1):
        coords = [v.co[i] for v in bm.verts]
        shift = (min(coords)+max(coords))/2
        for v in bm.verts:
            v.co[i] -= shift
    for i,target in enumerate((width,depth,height)):
        if target is not None:
            coords = [v.co[i] for v in bm.verts]
            scale = target/(max(coords)-min(coords))
            for v in bm.verts:
                v.co[i] *= scale
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(abs(v.co.z)<1e-6 for v in f.verts)],
                     context='FACES')


@item(2000)
def cushion_bone():
    quarter = [(0,.345),(.29,.35),(.43,.495),(.59,.55),(.76,.51),
               (.91,.378),(.95,.19),(.89,0)]
    edge = smooth(quarter+[(x,-y) for x,y in quarter[-2:0:-1]]+
                  [(-x,-y) for x,y in quarter]+[(-x,y) for x,y in quarter[-2:0:-1]], 2)
    # 봉제선 양쪽으로 도톰하게 부풀린다.
    start = len(bm.faces)
    profile = [(0,.77),(.032,.87),(.105,.95),(.195,.995),(.24,1),
               (.253,.991),(.266,1),(.35,.985),(.44,.925),(.497,.81),(.52,.64)]
    skin([[(x*k,y*k,z) for x,y in edge] for z,k in profile],milk)
    bm.faces.ensure_lookup_table()
    for f in bm.faces[start+4*len(edge):start+6*len(edge)]:
        f.material_index = mat('E8C99F',MATTE)
    pad = smooth([(0,.056),(.105,.005),(.16,-.095),(.117,-.158),
                  (0,-.14),(-.117,-.158),(-.16,-.095),(-.105,.005)],3)
    skin([[(x*k,(y+.05)*k-.05,z) for x,y in pad]
          for k,z in [(.94,.49),(1,.53),(.88,.552),(.66,.56)]],pink)
    for s in S:
        for x,y,r in [(.08,.15,12),(.216,.045,35)]:
            with at(s*x,y,.522,turn=-s*r):
                puff(0,0,0,.059,.078,.034,pink,10,4)
    finish_floor()


@item(3500)
def basket_yarn():
    # 한 겹의 연속 표면에 가로 홈과 엇갈린 세로 홈을 새긴다.
    rows = []
    n = 36
    def ring(r,z,phase=None):
        rows.append([((r-d)*cos(t),(r-d)*sin(t),z) for i,t in enumerate(angles(n))
                     for d in [.05 if phase is not None and i%4==phase else 0]])
    ring(.46,0)
    for j,(r,R) in enumerate([(.54,.61),(.615,.657),(.664,.69),(.697,.71),(.714,.717)]):
        z = .036+.13*j
        ring(r-.025,z)
        ring(r,z+.015,2*(j%2))
        ring(R,z+.12,2*(j%2))
    ring(.674,.69)
    ring(.595,.72)
    ring(.556,.49)
    skin(rows,tan)
    bm.faces.ensure_lookup_table()
    for j in range(5):
        for f in bm.faces[(3*j+3)*n:(3*j+4)*n]:
            f.material_index = toast
    tube([(.69*cos(t),.69*sin(t),.705) for t in angles(28)],.075,tan,7,True)
    for s in S:
        with at(s*.467,.31,.7,turn=s*28,lean=s*18):
            for y,w,h,col in [(0,.245,.605,tan),(-.077,.155,.465,pink)]:
                skin([[(w*k*cos(t),y+.107*k*sin(t),h*u) for t in angles(8)]
                      for u,k in [(0,1),(.46,.92),(.89,.41),(1,.15)]],col)
    for x,y,z,color,ang in [(0,.255,1.016,orange,30),(-.303,-.224,.88,mint,-37),(.303,-.224,.861,milk,42)]:
        with at(x,y,z,lean=ang):
            puff(0,0,0,.333,.333,.333,color,12,7)
            for u in (-.087,0,.087):
                r = sqrt(.326**2-u*u)
                tube([(u,-r*cos(t),r*sin(t)) for t in angles(10)],.039,color,5,True)
    tube(flow([(.286,-.48,.97),(.371,-.595,.89),(.42,-.663,.74),
               (.432,-.627,.54),(.466,-.593,.454),(.514,-.564,.437)],2),.024,milk,6)
    finish_floor(1.5,1.4,1.35)


def planter(color, sunflower=False):
    profile = ([(.397,0),(.5,.036),(.601,.143),(.65,.335),(.624,.63),(.555,.89)]
               if sunflower else [(.365,0),(.443,.033),(.51,.15),(.58,.445),(.6,.793),(.593,.91)])
    r,h = profile[-1]
    lathe(profile+[(r-.025,h+.033),(r-.087,h+.033),(r-.105,h+.01),(r-.104,h-.125)],color,22)
    lathe([(r-.082,h-.11),(r-.081,h-.023),(.31,h+.006)],ink,16)
    for i in range(6):
        t = i*2*pi/6
        puff(.36*cos(t),.36*sin(t),h-.022,.093,.086,.054,ink,6,3)


def smile(y,z,scale=1,bear=False):
    with at(y=y,z=z,size=scale):
        puff(0,-.01,0,.057,.043,.034,ink if bear else pink,10,4)
        tube([(0,-.01,-.013),(0,-.011,-.066)],.014,ink,6)
        for s in S:
            tube([(s*x,d,h) for x,d,h in [(0,-.014,-.058),(.025,-.012,-.079),
                  (.057,-.006,-.082),(.081,0,-.066),(.088,.003,-.045)]],.018,ink,6)


@item(2500)
def pot_carrot():
    planter(mat('F3D7A5'))
    lathe([(.19,.84),(.25,.94),(.234,1.049),(.175,1.113),(.093,1.132)],orange,16)
    for s in S:
        with at(z=1.08,turn=s*18,lean=s*47):
            tube([(0,0,0),(0,0,.36)],.033,lime,6)
            puff(0,0,.477,.114,.062,.29,lime,8,5)
            for k in S:
                puff(k*.078,0,.46,.076,.058,.16,lime,7,4,k*38)
    with at(0,0,1.074,lean=11):
        puff(0,0,.448,.107,.07,.49,lime,12,6)
        for s in S:
            for j in range(2):
                puff(s*.085,0,.48+j*.17,.072,.061,.165,lime,7,4,s*34)
    puff(0,-.54,.409,.319,.134,.233,milk,16,8)
    for s in S:
        with at(s*.16,-.55,.68,lean=s*18):
            puff(0,0,0,.094,.105,.197,milk,12,6)
            puff(0,-.085,.009,.048,.042,.127,pink,10,4)
        puff(s*.135,-.66,.44,.034,.037,.048,ink)
        puff(s*.201,-.632,.368,.058,.041,.042,pink)
    smile(-.674,.405,.87)
    finish_floor()

@item(2500)
def jar_honey():
    cream = mat('F8D497')
    honey = mat('FFAC12',GLOSS)
    lathe([(.365,0),(.481,.04),(.595,.18),(.65,.396),(.642,.644),
           (.574,.837),(.482,.97),(.48,1.08),(.417,1.09),(.4,.99)],cream,24)
    tube([(.477*cos(t),.477*sin(t),1.055) for t in angles(24)],.071,cream,7,True)
    lathe([(.426,1.004),(.432,1.061),(.372,1.074)],honey,24)
    with at(.177,.058,1.019,lean=34):
        lathe([(.05,0),(.054,.553),(.089,.571),(.106,.639),(.081,.705),(.035,.732)],tan,14)
    with at(turn=-24):
        tube([(0,-.33,1.06),(0,-.47,1.083),(0,-.541,1.045),(0,-.542,.96),
              (0,-.583,.845),(0,-.589,.812)], [.134,.164,.126,.074,.066,.038],honey,12)
        puff(.124,-.527,1.042,.09,.058,.082,honey)
    puff(0,-.593,.458,.366,.134,.292,tan,20,10)
    for s in S:
        puff(s*.274,-.533,.665,.13,.088,.131,tan,12,6)
        puff(s*.274,-.605,.665,.069,.045,.071,toast)
        puff(s*.154,-.71,.477,.041,.041,.053,ink)
    puff(0,-.715,.375,.16,.074,.111,cream,14,6)
    smile(-.789,.414,1,True)
    finish_floor()


@item(3000)
def pot_sunflower():
    planter(mint,True)
    tube([(0,0,.85),(0,0,1.98)],.055,lime,10)
    for s in S:
        with at(lean=s*57,z=.92):
            tube([(0,0,0),(0,0,.4)],.035,lime,7)
            skin([[(a*cos(t),a*.45*sin(t),z) for t in angles(8)]
                  for z,a in [(.142,.024),(.284,.139),(.45,.173),(.583,.127),(.72,.009)]],lime)
    with at(z=1.982,tilt=-17):
        for i in range(12):
            with at(lean=i*30):
                skin([[(a*cos(t),a*.64*sin(t)-.066*u*u,.212+.435*u) for t in angles(6)]
                      for u,a in [(0,.056),(.35,.113),(.61,.11),(.84,.071),(1,.012)]],sunny)
        puff(0,0,0,.304,.147,.304,tan,16,7)
        puff(0,-.128,0,.155,.042,.155,ink,12,4)
    puff(0,-.58,.423,.386,.151,.288,tan,16,7)
    puff(0,-.609,.328,.357,.134,.195,milk,12,5)
    for s in S:
        puff(s*.243,-.54,.649,.115,.091,.118,tan,12,6)
        puff(s*.243,-.615,.649,.063,.036,.071,pink,8,4)
        puff(s*.15,-.72,.464,.043,.04,.052,ink)
        puff(s*.226,-.703,.391,.063,.044,.049,pink)
        for j in range(2):
            tube([(s*.275,-.694,.394-j*.047),(s*.365,-.659,.418-j*.06),
                  (s*.435,-.627,.413-j*.079)],.01,ink,5)
    puff(0,-.687,.616,.056,.029,.092,milk,8,3)
    smile(-.739,.414,.9)
    finish_floor()


@item(3500)
def cushion_sheep():
    fleece = mat('FFF1D7',MATTE)
    skin([[(a*cos(t),.08+b*sin(t),z) for t in angles(16)]
          for a,b,z in [(.51,.6,.146),(.738,.756,.232),(.812,.812,.506),
                        (.768,.745,.836),(.675,.701,1.047),(.398,.49,1.155)]],fleece)
    for s in S:
        for k in S:
            lathe([(.087,0),(.122,.036),(.147,.29)],WOOD_L,8,s*.467,k*.51)
    for j,(count,r,z) in enumerate([(9,.634,.43),(8,.616,.738),(5,.375,.943)]):
        for t in angles(count):
            t += j*.28
            puff(r*cos(t),.08+r*sin(t),z,.332,.318,.304,fleece,10,5)
    puff(0,.08,1.027,.36,.36,.213,fleece,10,5)
    puff(0,.913,.899,.168,.164,.179,fleece,10,6)
    with at(0,-.749,.644,tilt=-12):
        puff(0,0,0,.404,.244,.318,mat('FFD9AE',MATTE),16,8)
        for s in S:
            with at(s*.489,-.014,.146,lean=s*67):
                puff(0,0,0,.109,.106,.246,WOOD_L,10,5)
                puff(0,-.085,.027,.057,.041,.17,pink,10,4)
            tube([(s*(.18+x),-.224+.23*x,z) for x,z in
                  [(-.053,.026),(-.038,.058),(0,.074),(.038,.058),(.053,.026)]],.021,ink,7)
            puff(s*.255,-.194,-.062,.069,.048,.05,pink,10,4)
        smile(-.246,-.023,1.12,True)
        for i in range(-2,3):
            puff(.154*i,-.162,.316-.029*i*i,.147,.17,.139,fleece,9,4)
    finish_floor(1.9,2,1.2)


@item(1200)
def photo_frame():
    # 원판의 앞면은 y=-.12, 테 안쪽은 반지름 .62
    with at(z=.85,tilt=90):
        n = 32
        lathe([(.809,0),(.85,.042),(.85,.114),(.81,.165),(.757,.181),
               (.719,.153),(.697,.129),(.673,.165),(.642,.164),(.62,.143),(.62,.12)],tan,n)
        bm.faces.ensure_lookup_table()
        for f in bm.faces[6*n:10*n]:
            f.material_index = toast
        bm.faces[-1].material_index = milk
        with at(y=1.09):
            lathe([(.036,0),(.064,.071),(.049,.097)],tan,12)
    for s in S:
        tube([(0,-.04,1.945),(s*.263,-.039,1.611)],.024,toast,6)
        with at(s*.069,-.173,1.674,lean=-s*26):
            slab([(-.078,-.316),(0,-.252),(.078,-.316),(.069,.028),(-.069,.028)],.068,mint,.01)
        skin([[(s*x,-.2+a*cos(t),1.678+b*sin(t)+.21*x) for t in angles(8)]
              for x,a,b in [(.035,.073,.059),(.249,.088,.138),(.321,.08,.144),(.36,.056,.106),(.356,.032,.074),(.255,.035,.064)]],mint)
    puff(0,-.213,1.677,.095,.081,.094,mint,10,4)


def views():
    scene.render.engine = 'CYCLES'
    scene.cycles.samples,scene.cycles.use_denoising = 6,True
    scene.render.resolution_x,scene.render.resolution_y = 1280,680
    scene.view_settings.view_transform = 'Standard'
    scene.world = bpy.data.worlds.new('studio')
    if not scene.world.use_nodes:
        scene.world.use_nodes = True
    bg = next(n for n in scene.world.node_tree.nodes if n.type=='BACKGROUND')
    bg.inputs[0].default_value = (.59,.64,.71,1)
    sun = bpy.data.objects.new('sun',bpy.data.lights.new('sun','SUN'))
    scene.collection.objects.link(sun)
    sun.data.energy,sun.data.angle = 2.5,.36
    sun.rotation_euler = (radians(40),radians(-24),0)
    cam = scene.camera = bpy.data.objects.new('camera',bpy.data.cameras.new('camera'))
    scene.collection.objects.link(cam)
    cam.data.type,cam.data.ortho_scale = 'ORTHO',16
    cam.location = (0,-25,0)
    cam.rotation_euler = (pi/2,0,0)
    for label,az,el in [('front',0,0),('iso',36,34),('back',180,0)]:
        for i,(parts,lo,hi) in enumerate(H._made):
            mid = (Vector(lo)+Vector(hi))/2
            rot = Matrix.Rotation(radians(el),4,'X') @ Matrix.Rotation(radians(-az),4,'Z')
            scale = 3.53/max(hi[j]-lo[j] for j in range(3))
            for obj in parts:
                obj.matrix_world = Matrix.Translation((4*(i%4)-6+2*(i//4),0,2-4*(i//4))) @ rot @ Matrix.Scale(scale,4) @ Matrix.Translation(-mid)
        scene.render.filepath = str(root/('.godot/home_regular_a_'+label+'.png'))
        bpy.ops.render.render(write_still=True)


preview = 'render' in sys.argv
if preview:
    sys.argv.remove('render')
run()
if preview:
    views()
