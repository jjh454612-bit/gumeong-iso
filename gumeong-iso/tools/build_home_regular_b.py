"""단골 선물 2. Blender -b -P tools/build_home_regular_b.py -- views"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import home_kit as H
from home_kit import *

S = (-1, 1)
MILK, MINT, INK = mat('FFF0CA'), mat('76C2A5'), mat('442923', GLOSS)
OAK, PEACH, SUN = mat('DCA36B'), mat('FFAC95'), mat('FFC447')
JADE, LIME, ROSE = mat('A0D7C0'), mat('A9CE54'), mat('FF95AA')

def angles(n):
    return [2*pi*i/n for i in range(n)]

def egg(x,y,z,a,b,c,m,n=12,k=5,**rot):
    with at(x,y,z,**rot):
        skin([[(a*cos(t)*cos(u), b*cos(t)*sin(u), c*sin(t)) for u in angles(n)]
              for t in [pi*(j/k-.5)*1.0 for j in range(k+1)]],m)

def finish_item(w,d,h,wall=False):
    bm.normal_update()
    for i,size in enumerate((w,d,h)):
        vals = [v.co[i] for v in bm.verts]
        lo,hi = min(vals),max(vals)
        base = lo if i==2 else hi if wall and i==1 else (lo+hi)/2
        for v in bm.verts:
            v.co[i] = (v.co[i]-base)*size/(hi-lo)
    if not wall:
        bmesh.ops.delete(bm,geom=[f for f in bm.faces if all(abs(v.co.z)<1e-6 for v in f.verts)],context='FACES')
    bm.normal_update()

@item(limit=4000)
def rocking_horse():
    for s in S:
        # 양 끝이 둥글게 감기는 흔들판
        with at(s*.445,0,.12,turn=90):
            skin([[(y,dx,z+.19*y*y) for dx,z in rr(.18*scale,.24*scale,.046*scale,1)]
                  for y,scale in [(-1.31,.32),(-1.28,.78)]+[(i*.2,1) for i in range(-6,7)]+[(1.28,.78),(1.31,.32)]],OAK)
        tube([(-.45,s*.82,.255),(.45,s*.82,.255)],.084,OAK,8)
        for t in S:
            tube([(s*.35,t*.855,.26),(s*.35,t*.81,.44),(s*.31,t*.61,.94),(s*.29,t*.48,1.1)],
                 [.122,.13,.164,.13],OAK,8)
            tube([(s*.35,t*.86,.245),(s*.35,t*.85,.28),(s*.35,t*.81,.445)],
                 [.115,.148,.145],WOOD_D,8)
            egg(s*.53,t*.85,.26,.028,.038,.038,WOOD_D,6,3)
    egg(0,.04,1.11,.417,.91,.46,OAK,16,8)
    tube([(0,-.36,1.06),(0,-.55,1.28),(0,-.67,1.62),(0,-.73,1.98)],
         [.37,.39,.29,.24],OAK,14)
    egg(0,-.87,1.96,.34,.456,.365,OAK,16,7,tilt=24)
    egg(0,-1.178,1.8,.29,.264,.241,WOOD_L,14,6,tilt=25)
    for s in S:
        egg(s*.212,-.744,2.305,.099,.114,.225,OAK,10,5,lean=s*17)
        egg(s*.225,-.828,2.33,.061,.055,.141,WOOD_D,8,4,lean=s*17)
        egg(s*.277,-1.055,2.018,.063,.067,.068,INK,9,4)
        egg(s*.115,-1.405,1.857,.034,.042,.046,WOOD_D,8,4)
        tube([(s*.21,-.76,2.24),(s*.35,-.841,2),(s*.304,-1.165,1.825)],.032,WOOD_D,7)
        egg(s*.31,-1.167,1.826,.052,.058,.056,MINT,8,4)
        egg(s*.354,-.84,2,.058,.062,.062,MINT,8,4)
    with at(0,-1.167,1.829,tilt=116):
        tube([(.302*cos(i),.258*sin(i),0) for i in angles(18)],.034,WOOD_D,6,True)
    for i in range(5):
        egg(0,-.293-.087*i,1.6+.155*i,.167,.17,.178,MILK,12,5)
    for s in (-1,0,1):
        egg(.11*s,-.966,2.291-.03*s*s,.104,.247,.105,MILK,9,4,tilt=19,turn=16*s)
    tube([(0,.71,1.25),(0,.97,1.425),(0,1.137,1.36),(0,1.226,1.19),
          (0,1.261,.984),(0,1.36,.875),(0,1.497,.928)],
         [.085,.134,.162,.175,.162,.106,.02],MILK,12)
    # 안장과 배띠
    with at(0,.12,1.11,tilt=90):
        lathe([(.414,-.078),(.465,-.067),(.465,.067),(.414,.078)],MINT,14)
    for r,l,m in [(.495,.374,mat('CA7447')),(.521,.281,MINT)]:
        skin([[(q*sin(a),.116+y,1.107+q*cos(a)+.055*(y/l)**4) for i in range(11)
               for a in [(i-5)*.21] for q in [r]]+
              [((r-.075)*sin(i*.21),.116+y,1.107+(r-.075)*cos(i*.21)+.055*(y/l)**4) for i in range(5,-6,-1)]
              for y in (-l,-.65*l,.65*l,l)],m)
    finish_item(1.1,2.6,2.5)

@item(limit=3000)
def mirror_lion():
    orange = mat('F29946')
    with at(0,0,1,tilt=90):
        lathe([(.84,0),(.86,.041),(.86,.167)],orange,24)
        for i in range(15):
            with at(turn=i*24):
                egg(0,-.805,.122,.221,.227,.11,orange,12,4,turn=12 if i else 0)
        for s in S:
            egg(s*.641,.621,.17,.227,.227,.095,SUN,16,4)
            egg(s*.641,.621,.239,.135,.135,.043,mat('DE7944'),14,4)
        lathe([(.718,.139),(.735,.16),(.735,.24),(.71,.263)],WOOD,32)
        lathe([(.604,.249),(.604,.279)],MIRROR,36)
        tube([(.664*cos(a),.664*sin(a),.255) for a in angles(36)],.072,WOOD_L,7,True)
    crown = [(-.222,1.87),(.222,1.87),(.269,2.177),(.119,2.068),(0,2.264),(-.119,2.068),(-.269,2.177)]
    skin([[(x*q,y,2+(z-2)*q) for x,z in crown] for y,q in [(-.16,.95),(-.195,1),(-.298,1),(-.326,.939)]],SUN)
    egg(0,-.25,1.9,.244,.109,.054,SUN,16,4)
    for s in (-1,0,1):
        egg(.268*s,-.25,2.262-.08*abs(s),.054,.064,.054,SUN,10,4)
    finish_item(2,.35,2.3,True)

@item(limit=600)
def painting_tiger():
    h = 2.02/1.27
    z = h/2+.19
    with at(z=z,tilt=90):
        skin([[(x,y,d) for x,y in rr(2.35,h+.33,.02,2)] for d in [0,.128]],MILK)
        skin([[(x,y,d) for x,y in rr(2.02+2*r,h+2*r,c,2)]
              for r,d,c in [(0,.095,.001),(0,.158,.001),(.025,.185,.009),(.06,.192,.013),(.156,.2,.022),(.19,.167,.035),(.19,.03,.035),(.16,.007,.025)]],WOOD,closed=True)
        for s in S:
            tube([(s*.49,z-.056,.056),(0,2.141-z,.056)],.014,WOOD_D,7)
        disc(.059,.112,WOOD_D,y=2.141-z,e=.021,seg=12)
        disc(.037,.022,WOOD_L,y=2.141-z,z=.104,e=.008,seg=10)





def eye(x,y,z,r):
    egg(x,y,z,r,.86*r,1.19*r,INK,10,5)
    egg(x-r*.23,y-r*.73,z+r*.39,r*.27,r*.23,r*.27,MILK,6,3)

@item(limit=4000)
def pot_elephant():
    lathe([(.24,.269),(.46,.35),(.581,.57),(.6,.837),(.55,1.067),(.441,1.215),
           (.405,1.243),(.354,1.243),(.343,1.155)],JADE,20,y=.182)
    lathe([(.355,1.166),(.359,1.205)],SOIL,18,y=.182)
    for s in S:
        for t in S:
            x,y = s*.314,.117+t*.387
            lathe([(.136,0),(.162,.028),(.182,.444),(.16,.535)],JADE,12,x,y)
            for i in (-1,0,1):
                egg(x+.086*i,y-.145+.027*i*i,.058,.046,.038,.053,MILK,7,3)
    tube([(0,.666,.884),(0,.863,.992),(0,1.018,.922),(0,1.079,.744),
          (0,1.01,.576),(0,.857,.478),(0,.691,.478)],.062,JADE,9)
    egg(0,-.427,.866,.468,.448,.472,JADE,16,8)
    for s in S:
        with at(.481*s,-.415,.934,turn=s*33,tilt=90):
            lathe([(.164,-.096),(.263,-.046),(.292,.034),(.282,.095),(.249,.137),(.215,.129),(.201,.084)],JADE,16)
            egg(0,0,.08,.22,.22,.037,PEACH,16,4)
        eye(s*.203,-.833,.892,.052)
        egg(s*.298,-.773,.776,.079,.053,.048,PEACH,10,4,turn=s*34)
    tube([(-.208,-.814,.722),(-.126,-.848,.653),(0,-.843,.628),(.126,-.848,.653),(.208,-.814,.722)],.024,INK,7)
    tube([(0,-.719,.83),(0,-.904,.743),(0,-1.073,.727),(0,-1.204,.784),
          (0,-1.3,.933),(0,-1.353,1.021),(0,-1.393,1.057)],
         [.185,.157,.133,.117,.087,.085,.109],JADE,12)
    egg(0,-1.395,1.06,.072,.067,.022,LEAF_D,10,4,tilt=48)
    for i in range(9):
        with at(y=.182,turn=40*i):
            h = [1.79,1.64,1.87,1.68,1.933,1.59,1.743,1.86,1.61][i]
            tube([(.042,0,1.183),(.171,0,h-.219),(.334,0,h)],.022,LEAF_D,6)
            for x,y,z,l,turn,tilt in [(.314,0,h-.027,.472,0,43 if i%2==0 else 12),(.171,0,h-.219,.385,52,25)]:
                with at(x,y,z,turn=turn,lean=-tilt):
                    skin([[(l*t,.159*w*cos(u),.073*w*sin(u)-.077*t*t) for u in angles(6)]
                          for t,w in [(0,.065),(.32,.924),(.63,.878),(1,.025)]],LIME if i%3 else LEAF_D)
    finish_item(1.5,2.2,2.2)

def pad(x,y,r,turn):
    with at(x,y,.534,turn=turn):
        path = [(0,0)]+[(r*cos(a),r*sin(a)) for a in [i*5.8/20 for i in range(21)]]
        skin([[(u*q,v*q,z) for u,v in path] for z,q in [(-.029,.97),(.015,1),(.045,.957)]],LIME)

@item(limit=3500)
def pond_turtle():
    lathe([(.721,0),(.823,.024),(.951,.109),(1.05,.255),(1.099,.435),(1.094,.58),
           (1.071,.626),(1.015,.639),(.982,.605),(.974,.456)],JADE,36)
    lathe([(.99,.469),(.99,.538)],WATER,36)
    pad(.354,.012,.497,-97)
    pad(-.582,-.155,.286,-20)
    with at(.328,.012,.585,turn=8):
        egg(0,.073,.113,.263,.297,.239,LEAF_D,16,6)
        egg(0,.065,.064,.29,.319,.076,LIME,16,4)
        for s in S:
            for t in S:
                egg(.244*s,.041+t*.171,.042,.116,.069,.058,LIME,10,4,turn=31*s*t)
        # 등딱지의 육각 무늬
        for i in range(6):
            with at(y=.073,turn=i*60):
                egg(.154,0,.28,.108,.091,.036,JADE,8,4,lean=36)
        egg(0,.073,.344,.114,.114,.031,JADE,12,4)
        egg(0,-.248,.18,.194,.186,.176,LIME,16,7)
        for s in S:
            x = s*.082
            tube([(x+.036*i,-.428+s*.019*i,.206+.026*(1-i*i)) for i in (-1,-.5,0,.5,1)],.021,INK,7)
            egg(s*.123,-.389,.158,.039,.044,.026,ROSE,9,4)
        tube([(.056*i,-.439+.009*i*i,.141+.02*i*i) for i in (-1,-.5,0,.5,1)],.016,INK,7)
    with at(-.451,.387,.532):
        tube([(0,0,0),(0,0,.179)],.022,LEAF_D)
        for i in range(12):
            with at(turn=i*30):
                egg(.123 if i%2 else .064,0,.21 if i%2 else .253,.152,.079,.046,ROSE,9,4,lean=-16 if i%2 else -56)
        egg(0,0,.306,.09,.09,.078,SUN,10,4)
    finish_item(2.2,2,.95)





@item(limit=4000)
def lamp_igloo():
    ice, seam, tux = mat('FFF4DD'), mat('DFBE98'), mat('404057')
    def dome(t):
        return 1.1*cos(t),1.5*sin(t)
    bands = [0,.254,.524,.825,1.141,1.4]
    lathe([(r*.858,z*.93) for r,z in map(dome,[i*pi/18 for i in range(9)])],seam,20)
    for j,n in enumerate([13,11,9,7,5]):
        bot,top = bands[j:j+2]
        for i in range(n):
            a = 2*pi*(i+.5*(j%2))/n
            rows = []
            for inset,bevel in [(.098,.003),(.018,.003),(0,.022)]:
                ring = []
                for dx,dy in rr(2*pi/n-2*bevel,top-bot-2*bevel,.022,1):
                    r,z = dome((bot+top)/2+dy)
                    ring.append(((r-inset)*sin(a+dx),-(r-inset)*cos(a+dx),0 if z<.005 else z))
                rows.append(ring)
            skin(rows,ice)
    egg(0,0,1.459,.223,.223,.046,ice,16,4)
    # 아치와 빛이 들어오는 안쪽 판
    path = [(-.302,0),(.302,0)]+[(.302*cos(i*pi/16),.401+.302*sin(i*pi/16)) for i in range(17)]
    skin([[(x,y,z) for x,z in path] for y in (-.76,-1.125)],GLOW)
    for s in S:
        for i in range(2):
            with at(s*.368,-1.079,.101+.202*i):
                loft([(-.101,.134,.473,.02),(-.085,.17,.51,.03),(.085,.17,.51,.03),(.101,.134,.473,.02)],ice,1)
    for i in range(5):
        a = (i+.5)*pi/5
        skin([[(r*cos(t),y,.4+r*sin(t)) for d,y in rr(pi/5-b,.51-b,.034,1,y=-1.079)
               for t in [a+d]] for r,b in [(.28,.043),(.299,.005),(.442,.005),(.461,.052)]],ice)
    with at(.746,-.986,turn=8):
        egg(0,0,.229,.218,.173,.217,tux,12,6)
        egg(0,0,.451,.203,.178,.203,tux,12,6)
        egg(0,-.122,.22,.16,.084,.176,ice,10,5)
        for s in S:
            egg(.071*s,-.13,.448,.106,.068,.126,ice,10,5)
            egg(.087*s,-.197,.463,.024,.038,.03,INK,8,4)
            egg(.211*s,-.024,.244,.059,.064,.129,tux,8,4,lean=-s*34)
            egg(.109*s,-.052,.031,.071,.079,.031,SUN,8,4)
        egg(0,-.202,.418,.056,.059,.033,SUN,8,4)
    finish_item(2.2,2.2,1.5)

def views():
    scene.render.engine = 'CYCLES'
    scene.cycles.samples,scene.cycles.use_denoising = 5,True
    scene.render.resolution_x,scene.render.resolution_y = 1200,800
    scene.view_settings.view_transform = 'Standard'
    world = scene.world = bpy.data.worlds.new('world')
    world.use_nodes = True
    bg = next(q for q in world.node_tree.nodes if q.type=='BACKGROUND')
    bg.inputs[0].default_value,bg.inputs[1].default_value = (.76,.812,.88,1),.83
    sun = bpy.data.objects.new('sun',bpy.data.lights.new('sun','SUN'))
    scene.collection.objects.link(sun)
    sun.data.energy,sun.data.angle = 2.1,.36
    cam = scene.camera = bpy.data.objects.new('cam',bpy.data.cameras.new('cam'))
    scene.collection.objects.link(cam)
    cam.data.type,cam.data.ortho_scale = 'ORTHO',9.3
    for label,vec in [('front',(0,-1,0)),('iso',(.85,-1,.77)),('back',(0,1,0))]:
        q = (-Vector(vec)).to_track_quat('-Z','Y')
        cam.location,cam.rotation_euler = q @ Vector((0,0,20)),q.to_euler()
        sun.rotation_euler = Vector((.45,-vec[1]*.63,-1)).to_track_quat('-Z','Y').to_euler()
        for i,(parts,lo,hi) in enumerate(H._made):
            for obj in parts:
                obj.location = q @ Vector(((i%3-1)*3.1,1.55-3.1*(i//3),0))-(Vector(lo)+Vector(hi))*.5
        scene.render.filepath = str(root/'.godot'/('home_regular_b_'+label+'.png'))
        bpy.ops.render.render(write_still=True)

preview = 'views' in sys.argv
if preview: sys.argv.remove('views')
run()
if preview:
    views()



