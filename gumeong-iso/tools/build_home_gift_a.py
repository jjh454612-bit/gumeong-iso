"""개근 선물 가구. blender -b -P tools/build_home_gift_a.py [-- render]"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from home_kit import *
from home_kit import _made

MINT = mat('A8D2BC', MATTE)
MILK = mat('F6E6C8', MATTE)
OAK = mat('C79972')
INK = mat('492A23')
ROSE = mat('E8AB99', MATTE)
LIME = mat('C8D8AF')
SEAM = mat('997856')
TUFT = mat('699C86', MATTE)
SIDES = (-1, 1)


def center_floor():
    for axis in (0, 1):
        coords = [v.co[axis] for v in bm.verts]
        offset = (min(coords)+max(coords))/2
        for v in bm.verts:
            v.co[axis] -= offset
    bm.normal_update()
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(abs(v.co.z)<1e-6 for v in f.verts)],
                     context='FACES')


def oval(x, y, z, a, b, h, color, n=12, rings=6):
    skin([[(x+a*cos(t)*cos(i*2*pi/n), y+b*cos(t)*sin(i*2*pi/n), z+h*sin(t))
           for i in range(n)] for t in [pi*(j/rings-.5) for j in range(rings+1)]], color)


def feet(x, y, r=.12):
    for s in SIDES:
        for t in SIDES:
            loft_rows = []
            for radius, z in ((r*.7,0),(r*.84,.024),(r,.32)):
                loft_rows.append([(s*(x-.06*z/.32)+radius*cos(i*pi/6),
                                   t*(y-.06*z/.32)+radius*sin(i*pi/6),z) for i in range(12)])
            skin(loft_rows, OAK)


def plush(w, h, d, color):
    # 쿠션 가운데는 도톰하게, 모서리는 얇게 잡는다.
    rows = []
    for depth, k in [(-1,.43),(-.82,.78),(-.49,.94),(0,1),(.49,.94),(.82,.78),(1,.43)]:
        rows.append([(x, depth*d/2, z) for x,z in rr(w*k,h*k,.09+(.25*(1-k)),3)])
    skin(rows,color)


def face(y, z, gap, scale, bear=False):
    with at(y=y,z=z,size=scale):
        for s in SIDES:
            oval(s*gap,-.017,0,.083,.06,.106,INK)
            oval(s*(gap+.16),-.012,-.132,.119,.046,.062,ROSE,10,4)
        if bear:
            oval(0,-.025,-.115,.34,.115,.252,MILK,16,7)
        nose_y = -.14 if bear else -.019
        oval(0,nose_y,-.064,.112 if bear else .078,.058,.067,INK)
        tube([(0,nose_y,-.083),(0,nose_y,-.176)],.029,INK,6)
        for s in SIDES:
            tube([(s*x,nose_y+.009,-.16-h) for x,h in
                  [(0,0),(.045,.049),(.095,.061),(.14,.045),(.16,.008)]],
                 [.029,.029,.029,.028,.023],INK,7)


def arch(w, bottom, top, rise, y, d, color, bevel):
    profile = [(-w/2,bottom),(w/2,bottom)]
    profile += [(w/2*cos(i*pi/22),top-rise+rise*sin(i*pi/22)) for i in range(23)]
    slab(profile,d,color,bevel,y)


@item(5000)
def bed_bear():
    feet(1.2,2.09,.154)
    box(2.86,4.69,.43,OAK,.17,.08,z=.255,seg=4)
    arch(2.88,.32,2.81,1.04,2.155,.39,OAK,.105)
    for s in SIDES:
        with at(s*1.04,2.16,2.59,tilt=90):
            disc(.406,.34,OAK,z=-.17,e=.11,seg=24)
            disc(.242,.08,MILK,z=.115,e=.037,seg=20)
    face(1.96,2.135,.455,1.21,True)
    box(2.68,4.24,.39,MILK,.22,.13,y=-.125,z=.61,seg=4)
    with at(y=1.32,z=1.18,tilt=100):
        plush(1.99,1.1,.51,MILK)
    # 이불 양끝은 매트리스 옆으로 감아 넣는다.
    for y,d,c,extra in [(-.705,2.67,MINT,0),(.42,.62,MILK,.045)]:
        half = [(1.15,1.19),(1.29,1.17),(1.39,1.11),(1.435,1.01),
                (1.44,.72),(1.425,.655),(1.38,.632),(1.33,.652),(1.306,.74),(1.25,.95)]
        outline = [(s*(x+extra),z+extra) for s in SIDES for x,z in (half[::-1] if s<0 else half)]
        skin([[(x*(1-.036*k),y+t*d/2,.91+(z-.91)*(1-.24*k)) for x,z in outline]
              for t,k in [(-1,1),(-1+.044/d,.26),(-1+.16/d,0),(1-.16/d,0),(1-.044/d,.26),(1,1)]],c)
    center_floor()


def arm(x, color, edging):
    half = [(.145,.25),(.19,.32),(.193,.88),(.25,1.04),(.259,1.156),
            (.22,1.265),(.137,1.344),(.05,1.377)]
    contour = [(s*u,h) for s in SIDES for u,h in (half[::-1] if s<0 else half)]
    start = len(bm.faces)
    skin([[(x+u*k,y,.81+(z-.81)*(1-(1-k)*.37)) for u,z in contour]
          for y,k in [(-1,.76),(-.984,.87),(-.945,.98),(-.86,1),(.69,1),(.81,.92),(.85,.69)]],color)
    for f in list(bm.faces)[start:start+16]+[list(bm.faces)[-2]]:
        f.material_index = edging


def cat_back(s):
    # 바깥쪽 귀부터 등판까지 하나의 윤곽으로 잇는다.
    rim = [(.72,-.74),(.85,-.69),(.91,-.56),(.917,-.12),(.9,.34),
           (.865,.61),(.81,.88),(.75,1.04),(.68,1.12),(.59,1.13),
           (.46,1.07),(.29,.94),(.14,.81),(.04,.77),(-.23,.77),
           (-.54,.75),(-.72,.71),(-.83,.64),(-.9,.53),(-.915,.37),
           (-.915,-.51),(-.88,-.64),(-.78,-.72),(-.56,-.74)]
    rows = []
    for y,k in [(.307,.17),(.279,.084),(.205,.025),(.08,0),
                (-.08,0),(-.205,.025),(-.279,.084),(-.307,.17)]:
        ring = []
        for (x,z),(u,v) in zip(rim,K._inset(rim,k)):
            ear = min(1,max(0,(z-.45)/.4))
            bevel = 1-.58*ear
            ring.append((s*(x+(u-x)*bevel),y*(1-.18*ear),z+(v-z)*bevel))
        rows.append(ring)
    # 방사형으로 천을 당겨 단추 둘레가 오목해지도록 한다.
    cx, cz = -.092,.307
    for r,y in [(.284,-.334),(.18,-.333),(.106,-.3),(.075,-.262)]:
        rows.append([(s*(cx+r*cos(a)),y,cz+r*sin(a))
                     for a in (atan2(z-cz,x-cx) for x,z in rim)])
    skin(rows,MINT)
    for f in list(bm.faces)[-len(rim)-2:-2]:
        f.material_index = TUFT
    oval(s*cx,-.275,cz,.074,.04,.074,MINT,12,5)
    inner = [(.261,.713),(.694,.6),(.674,.809),(.599,.991),(.467,.921)]
    with at(y=-.251,z=.752,tilt=-10):
        slab([(s*x,z-.752) for x,z in smooth(inner,3)[::s]],.112,ROSE,.039)


@item(5000)
def sofa_cat():
    feet(1.71,.805)
    box(3.79,1.9,.36,MINT,.21,.093,z=.224)
    for s in SIDES:
        arm(s*1.714,MINT,MINT)
        box(1.496,1.42,.32,MILK,.23,.137,s*.754,-.263,.53,4)
        with at(s*.917,.67,1.3,tilt=-6):
            cat_back(s)
        with at(s*1.18,-.085,1.157,-s*29,tilt=-16,lean=s*11):
            plush(.812,.829,.409,MINT if s<0 else MILK)
    path = flow([(1.79,.69,.873),(1.984,.83,.646),(2.055,.533,.505),
                 (2.08,.064,.59),(2.088,-.211,.805)],3)
    path += [(2.088-.026*i/6,.036-.27*cos(a),.913+.27*sin(a))
             for i,a in enumerate([-.14,.12,.38,.64,.9,1.16],1)]
    start = len(bm.faces)
    tube(path+[(2.06,-.05,1.202),(2.06,.001,1.218)],
         [.137]*12+[.14,.153,.159,.16,.16,.15,.125,.092,.031],MINT,12)
    for f in list(bm.faces)[start+12*12:-2]+[list(bm.faces)[-1]]:
        f.material_index = MILK
    center_floor()


@item(4000)
def chair_rabbit():
    feet(.887,.814)
    box(2.063,1.924,.376,MILK,.219,.116,z=.228)
    box(1.72,1.861,.375,MINT,.18,.085,y=-.072,z=.237)
    box(1.674,1.478,.338,MILK,.24,.147,y=-.257,z=.512,seg=4)
    arch(1.994,.454,2.193,.785,.673,.65,MILK,.158)
    for s in SIDES:
        arm(.861*s,MILK,MINT)
        with at(.398*s,.682,2.517,lean=s*13):
            oval(0,0,0,.235,.171,.624,MILK,16,12)
            oval(0,-.129,.038,.133,.074,.451,ROSE,14,10)
    face(.348,1.784,.374,.83)
    with at(y=-.078,z=1.119,tilt=-19,lean=-7):
        plush(1.191,.694,.404,MINT)
    center_floor()


def tile(points, color):
    # 각 변을 같은 거리만큼 안으로 접어 모서리 폭을 맞춘다.
    rows = []
    for z,d in [(.887,0),(.906,0),(.923,.007),(.933,.026)]:
        row = []
        for i,p in enumerate(points):
            a = (Vector(p)-Vector(points[i-1])).normalized()
            b = (Vector(points[(i+1)%len(points)])-Vector(p)).normalized()
            v = (a+b)*(d/(1+a.dot(b)))
            row.append((p[0]-v.y,p[1]+v.x,z))
        rows.append(row)
    skin(rows,color)
    bm.faces.ensure_lookup_table()
    bm.faces.remove(bm.faces[-2])  # 나무판 속 밑면


@item(4000)
def table_turtle():
    lathe([(1.08,.472),(1.18,.51),(1.205,.59),(1.18,.69)],OAK,28)
    # 나무 테두리 여섯 조각 사이에 얕은 홈을 판다.
    angles = [(i*pi/3+t,t==0) for i in range(6)
              for t in (0,.02,pi/15,2*pi/15,3*pi/15,4*pi/15,pi/3-.02)]
    skin([[((r-.017*groove)*cos(a),(r-.017*groove)*sin(a),z+groove*delta)
           for a,groove in angles] for r,z,delta in
          [(1.231,.664,.012),(1.28,.685,.009),(1.3,.733,0),
           (1.3,.821,0),(1.28,.869,-.009),(1.231,.89,-.012)]],OAK)
    lathe([(1.105,.872),(1.105,.895)],SEAM,36)
    radius, gap = .49, .05
    tile([(radius*cos(i*pi/3),radius*sin(i*pi/3)) for i in range(6)],MILK)
    x = radius*cos(pi/6)+gap
    y = (x-gap)/sqrt(3)
    outer = 1.062
    angle = pi/6-atan2(gap/2,sqrt(outer**2-(gap/2)**2))
    for i in range(6):
        with at(turn=30+60*i):
            arc = [(outer*cos(j*angle/4),outer*sin(j*angle/4)) for j in range(-4,5)]
            tile([(x,-y)]+arc+[(x,y)],LIME if i%2 else MINT)
    for i in range(4):
        with at(turn=45+90*i):
            lathe([(.164,0),(.204,.026),(.221,.102),(.195,.35),(.14,.56)],OAK,12,y=-1.01)
            for j in (-1,0,1):
                with at(y=-1.01,turn=j*31):
                    oval(0,-.193,.081,.058,.052,.079,MILK,7,3)
    tube([(0,1.03,.492),(0,1.247,.396),(0,1.433,.384),(0,1.532,.432)],
         [.168,.156,.095,.018],OAK,12)
    with at(y=-1.415,z=.469,tilt=-16,size=1.16):
        oval(0,0,0,.379,.413,.301,OAK,20,12)
        for s in SIDES:
            oval(.222*s,-.325,.048,.052,.05,.064,INK)
            oval(.269*s,-.277,-.045,.053,.043,.035,ROSE,10,4)
            oval(.046*s,-.411,.013,.014,.031,.015,INK,8,4)
        skin([[(x,-.386+.92*x*x+.033*cos(j*pi/4),-.119+2.05*x*x+.021*sin(j*pi/4))
               for j in range(8)] for x in [i*.034 for i in range(-5,6)]],INK)
    center_floor()


def palette_export(obj):
    # 공용 틀의 메시와 법선 처리를 그대로 쓰고 최종 GLB에 색판 UV를 넣는다.
    mesh = obj.data
    slots = sorted(set(p.material_index for p in mesh.polygons))
    row = []
    for slot in slots:
        rgb = bytes.fromhex(mesh.materials[slot].name[:6])
        row.extend(([c/255 for c in rgb]+[1])*4)
    image = bpy.data.images.new('palette',4*len(slots),4)
    image.pixels = row*4
    image.pack()
    material = bpy.data.materials.new('fabric_wood')
    material.use_nodes = material.use_backface_culling = True
    tree = material.node_tree
    shader = next(n for n in tree.nodes if n.type == 'BSDF_PRINCIPLED')
    shader.inputs['Roughness'].default_value = .68
    tex = tree.nodes.new('ShaderNodeTexImage')
    tex.image, tex.interpolation = image,'Closest'
    tree.links.new(tex.outputs[0],shader.inputs['Base Color'])
    uv = mesh.uv_layers.new(name='palette')
    for p in mesh.polygons:
        u = (slots.index(p.material_index)+.5)/len(slots)
        for loop in p.loop_indices:
            uv.data[loop].uv = (u,.5)
        p.material_index = 0
    mesh.materials.clear()
    mesh.materials.append(material)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    path = root/'shop3d/models/homes'/(obj.name.removesuffix('Main')+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(path),use_selection=True,export_yup=True,
                              export_apply=True,export_texcoords=True,export_vertex_color='NONE')


run()
for (obj,),lo,hi in _made:
    obj.location = (0,0,0)
    palette_export(obj)
