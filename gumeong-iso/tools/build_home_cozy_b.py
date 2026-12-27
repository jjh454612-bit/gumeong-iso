"""Blender -b -P tools/build_home_cozy_b.py -- views"""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import home_kit as H
from home_kit import *

S = (-1, 1)

def angles(n):
    return [i*2*pi/n for i in range(n)]

def block(w,d,h,m,x=0,y=0,z=0,r=0,e=0,n=2):
    if not r:
        skin([[(x+i*w/2,y+j*d/2,t) for i,j in ((1,1),(-1,1),(-1,-1),(1,-1))]
              for t in (z,z+h)],m)
    else:
        rings = [(z,e),(z+e,0),(z+h-e,0),(z+h,e)] if e else [(z,0),(z+h,0)]
        loft([(t,w-2*k,d-2*k,r-k,x,y) for t,k in rings],m,n)

def cyl(r,h,m,x=0,y=0,z=0,n=12,e=0):
    lathe([(r-e,z),(r,z+e),(r,z+h-e),(r-e,z+h)] if e else [(r,z),(r,z+h)],m,n,x,y)

def ring(r,t,m,z,n=32,k=6):
    tube([(r*cos(a),r*sin(a),z) for a in angles(n)],t,m,k,True)

def finish(w,d,h):
    for i,size in enumerate((w,d,h)):
        vals=[v.co[i] for v in bm.verts]
        low,high=min(vals),max(vals)
        base=low if i==2 else (low+high)/2
        for v in bm.verts:
            v.co[i]=(v.co[i]-base)*size/(high-low)
    bm.normal_update()
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if all(abs(v.co.z)<1e-6 for v in f.verts)],context='FACES')

@item(3500)
def record_player():
    oak,edge,dark,cloth,vinyl,red=[mat(c) for c in ('B87A51','DC9F69','80492F','533930','322F34','E67454')]
    for s in S:
        for j in S:
            lathe([(.065,0),(.098,.42)],dark,10,s*1.24,j*.52)
            for v in list(bm.verts)[-20:]:
                if v.co.z==0: v.co.x+=s*.065
        block(.28,.16,.16,dark,s*.61,.565,1.49,.04)
    block(2.94,1.36,1.24,oak,z=.4,r=.07,e=.025)
    for z in (.34,1.58):
        block(3,1.41,.12,edge,z=z,r=.065,e=.025)
    for s in S:
        x=1.025*s
        block(.68,.1,1.1,edge,x,-.677,.47,.075,.018)
        block(.55,.08,.97,cloth,x,-.726,.535,.07,.015)
        # Woven speaker grilles
        for j in S:
            for i in range(-5,6):
                c=i*.118
                a,b=max(-.24,-.44-c),min(.24,.44-c)
                tube([(x+t,-.765,1.02+j*(t+c)) for t in (a,b)],.012,dark,4)
    block(1.26,.09,.43,dark,0,-.675,.54,.045)
    block(1.18,.09,.35,oak,0,-.717,.58,.04)
    tube([(-.19,-.74,.78),(-.16,-.84,.78),(.16,-.84,.78),(.19,-.74,.78)],.033,GOLD)
    block(1.06,.1,.21,cloth,0,-.68,1.295,.04)
    block(.91,.05,.031,edge,0,-.74,1.385)
    block(.05,.05,.096,GOLD,.09,-.78,1.35)
    for x in (-.43,-.143,.143,.43):
        with at(x,-.66,1.125,tilt=90):
            r=.098 if abs(x)>.2 else .058
            cyl(r,.103,dark,n=16)
            cyl(r*.85,.09,GOLD,z=.063,n=16,e=.016)
    block(1.62,1.22,.075,GOLD,0,-.035,1.665,.08,.016)
    cyl(.579,.09,vinyl,-.135,-.04,1.715,40,.018)
    cyl(.204,.05,red,-.135,-.04,1.79,24)
    cyl(.027,.07,GOLD,-.135,-.04,1.813)
    for x,y in ((-.675,-.477),(.655,-.477),(.651,.32)):
        cyl(.079,.083,cloth,x,y,1.72)
    cyl(.113,.13,vinyl,.651,.32,1.732,16)
    tube([(.651,.32,1.84),(.651,.32,1.947),(.51,-.055,1.93),(.28,-.28,1.86)],.035,GOLD)
    with at(.28,-.28,1.795,turn=-44):
        block(.12,.2,.093,cloth,r=.034,e=.018)
    with at(0,.518,1.63,tilt=-18):
        block(1.69,.164,1.07,oak,r=.055,e=.034)
        block(1.48,.06,.859,dark,0,-.073,.11,.025)
        block(1.34,.056,.724,oak,0,-.11,.178,.025)
    finish(3,1.55,2.6)

@item(4500)
def toy_train():
    wood,iron,teal,red,honey,light,coal=[mat(c) for c in
        ('A97146','82766B','419695','D55038','ECA54D','FFE19A','38474C')]
    bm.faces.layers.int.new('car')
    for a in angles(36):
        with at(turn=a*180/pi):
            block(.55,.101,.063,wood,1.33)
    for r in (1.16,1.5):
        skin([[(u*cos(a),u*sin(a),z) for a in angles(52)]
              for u,z in ((r-.033,.05),(r+.033,.05),(r+.033,.126),(r-.033,.126))],iron,False,True)
    for car in range(3):
        start=len(bm.faces)
        with at(turn=163-40*car):
            with at(x=1.315):
                block(.402,.787,.088,red if car==0 else coal,0,0,.265,.032,n=1)
                if car<2:
                    tube([(-.11,-.32,.292),(-.207,-.572,.292)],.038,coal,6)
                for s in S:
                    for y in (-.21,.21):
                        with at(s*.173,y,.22,lean=s*90):
                            cyl(.105,.087,coal,n=14)
                            cyl(.065,.054,honey if car else red,z=.06,n=10)
                if car==0:
                    with at(0,.394,.505,tilt=90):
                        cyl(.179,.532,honey,z=.042,n=20)
                        cyl(.19,.136,teal,n=20,e=.018)
                        cyl(.106,.082,coal,z=-.052)
                        cyl(.067,.075,light,z=-.095)
                    lathe([(.06,.62),(.06,.79),(.11,.845),(.11,.909),(.06,.91),(.053,.84)],coal,14,0,.248)
                    cyl(.066,.132,honey,0,.045,.635)
                    block(.39,.33,.498,honey,0,-.22,.327,.04)
                    for s in S:
                        for y in (-.285,-.156):
                            block(.063,.093,.172,wood,s*.193,y,.572)
                    block(.26,.07,.15,light,0,-.076,.584,.028)
                    slab([(-.254,.797),(-.254,.848),(-.143,.91),(0,.935),(.143,.91),(.254,.848),(.254,.797)],.432,red,.02,-.212)
                    loft([(.147,.43,.2,.028,0,.42),(.334,.355,.136,.025,0,.366)],red,1)
                    for x in (-.13,-.043,.043,.13):
                        tube([(x,.399,.327),(x,.52,.17)],.016,wood,5)
                elif car==1:
                    block(.42,.73,.367,teal,0,0,.327,.042)
                    for s in S:
                        for y in (-.215,0,.215):
                            block(.057,.137,.182,light,s*.214,y,.446,.024,n=1)
                    block(.508,.795,.091,honey,0,0,.664,.04,.016,1)
                    block(.375,.658,.046,wood,0,0,.727,.02,n=1)
                else:
                    loft([(.329,.38,.66,.036),(.685,.5,.77,.04),(.69,.401,.671,.035),(.415,.31,.565,.025)],red,1)
                    for s in S:
                        block(.066,.8,.069,honey,s*.234,0,.65)
                        block(.437,.066,.069,honey,0,s*.369,.65)
                        for y in (-.21,0,.21):
                            with at(s*.22,y,.441,lean=s*10):
                                block(.056,.121,.158,honey)
        bm.faces.ensure_lookup_table()
        for f in bm.faces[start:]: f[bm.faces.layers.int['car']]=car+1
    finish(3.2,3.2,1)

@item(4500)
def swing_chair():
    frame_m,cane,husk,cream,peach,ivory=[mat(c) for c in
        ('937056','D69B62','AB7146','FFE8C3','F2BB8E','FFFAE9')]
    ring(1,.075,frame_m,.075,36,6)
    for s in S:
        tube([(s*.75,.65,.072),(0,.88,.072)],.066,frame_m,7)
        tube([(s*.47,.738,.075),(0,.885,.707)],.054,frame_m,7)
    tube([(0,.885,.05),(0,.885,2.75)]+[(0,.885*cos(a),2.75+1.17*sin(a))
        for a in [i*pi/24 for i in range(1,14)]],.085,frame_m,10)
    for i in range(5):
        with at(0,-.036,3.848-i*.128,turn=i*90):
            tube([(.051*cos(a),0,.089*sin(a)) for a in angles(8)],.029,frame_m,4,True)
    # Elliptic opening, narrowed at the crown. The ribs wrap around the back.
    def shell(a,t):
        z=sin(a)*cos(t)
        return (.958*cos(a)*cos(t)*(1-.211*z),-.347+.237*z+1.204*sin(t),1.908+1.311*z)
    tube([shell(a,0) for a in angles(32)],.072,cane,7,True)
    for i in range(7):
        a=pi*i/7
        tube([shell(a,j*pi/14) for j in range(15)],.032,husk,5)
    for i in range(1,8):
        tube([shell(a,i*.193) for a in angles(20)],.029,cane,4,True)
    # Hanging loop under the final link
    tube([(.099*cos(a),-.03,3.243+.145*sin(a)) for a in angles(12)],.036,husk,6,True)
    with at(0,-.249,.755,tilt=-4):
        loft([(0,.78,.63,.286),(.084,1.16,.86,.415),(.245,1.395,.922,.45),
              (.365,1.346,.904,.448),(.424,1.12,.765,.361)],cream,4)
    for s in S:
        with at(.389*s,-.171,1.457,turn=s*-21,tilt=-17,lean=s*17):
            box(.667,.424,.719,peach,.202,.182,z=-.351,seg=2)
    with at(.08,.152,1.682,tilt=-17,lean=11):
        box(.846,.445,1.054,ivory,.209,.191,z=-.52,seg=2)
    finish(2.2,2.2,4)

@item(4500)
def popcorn_cart():
    red,cream,gold,rubber,steel,pop,glass=[mat(c) for c in
        ('DA4C40','FFE7B4','E3AB56','443A38','A9A4A0','FFCF75','BCEAF3')]
    g=K._order[glass]
    K._bsdf(g).inputs['Alpha'].default_value=.185
    g.surface_render_method='BLENDED'
    # Axles, wooden spokes and casters
    tube([(-.556,-.736,.459),(-.556,.736,.459)],.073,rubber)
    block(.265,1.104,.171,red,-.556,0,.424)
    for s in S:
        with at(-.556,s*.691,.459,tilt=-90*s):
            ring(.411,.052,rubber,0,24,5)
            ring(.362,.031,gold,0,20,4)
            for i in range(5):
                with at(turn=i*36):
                    for j in S: block(.322,.045,.052,gold,j*.215,z=-.026)
            cyl(.101,.168,gold,z=-.082)
            cyl(.065,.066,cream,z=.053)
        x,y=.618,s*.49
        block(.132,.134,.505,red,x,y,.207)
        with at(x+.046,y,.134,tilt=-90*s):
            cyl(.134,.095,rubber,z=-.048,n=12,e=.019)
            cyl(.064,.072,steel,z=.013)
        tube([(x,y+s*.069,.289),(x+.046,y+s*.069,.132)],.04,steel,6)
    block(1.566,1.164,.86,red,z=.551,r=.05,e=.021)
    for s in S:
        for x in (-.549,-.183,.183,.549):
            block(.171,.065,.654,cream,x,s*.587,.653)
        for y in (-.396,-.132,.132,.396):
            block(.069,.127,.742,cream,s*.787,y,.613)
        for z in (.629,1.302):
            block(1.395,.065,.041,gold,0,s*.589,z)
        for j in S:
            block(.084,.081,1.253,steel,.735*j,.536*s,1.411)
        tube([(.734,s*.495,1.208),(1.121,s*.495,1.326)],.052,gold)
    tube([(1.114,-.608,1.326),(1.114,.608,1.326)],.061,gold)
    for s in S:
        with at(1.114,s*.552,1.326,tilt=-s*90):
            cyl(.087,.086,gold)
    for z in (1.357,2.578):
        block(1.601,1.194,.098,steel,z=z,r=.036)
    # Shared corner edges, transparent on all four sides
    block(1.456,1.046,1.244,glass,z=1.369)
    loft([(1.389,1.401,.981,.06),(1.657,1.362,.925,.063),(1.911,.825,.471,.17)],pop,1)
    import random
    rng=random.Random(36)
    for i in range(8):
        for j in range(5):
            x,y=(i-3.5)*.161,(j-2)*.179
            z=1.755+.18*(1-max(abs(i-3.5)/3.5,abs(j-2)/2))+rng.uniform(-.045,.045)
            with at(x,y,z,turn=rng.randrange(90),lean=rng.randrange(-24,25)):
                skin([[(.126*cos(a)*sin(t),.126*sin(a)*sin(t),-.121*cos(t)) for a in angles(5)]
                     for t in (0,1.22,2,pi)],cream if rng.random()<.64 else pop)
    cyl(.049,.337,steel,z=2.322)
    lathe([(.222,2.084),(.288,2.14),(.288,2.416),(.33,2.443),(.33,2.482),(.123,2.524)],steel,16)
    for s in S:
        tube([(s*.252,0,2.204),(s*.396,0,2.217),(s*.447,0,2.278),(s*.447,0,2.631)],.036,steel)
    # Continuous canvas with shared seams. Each scallop has a rounded hem.
    rows=[[] for _ in range(4)]
    colors=[]
    for side in range(4):
        count=9 if side%2==0 else 7
        w,d=(1.844,1.448) if side%2==0 else (1.448,1.844)
        rot=Matrix.Rotation(side*pi/2,3,'Z')
        for i in range(count):
            for j in range(4):
                t=(i+.5-.5*cos(j*pi/4))/count-.5
                z=2.61-.096*sin(j*pi/4)
                for row,(shrink,h) in zip(rows,((.133,2.618),(0,z),(0,2.671),(.181,2.996))):
                    row.append(rot @ Vector(((w-2*shrink)*t,-d/2+shrink,h)))
                colors.append(red if i%2==0 else cream)
    start=len(bm.faces)
    skin(rows,red)
    bm.faces.ensure_lookup_table()
    for i,f in enumerate(bm.faces[start:-2]):
        f.material_index=colors[(i-1)%len(colors)]
    finish(2.2,1.6,3.3)


@item(4000)
def massage_chair():
    def box(w,d,h,m,r,e,x=0,y=0,z=0):
        loft([(z+t,w-2*k,d-2*k,r-k,x,y) for t,k in
              ((0,e),(e*.43,e*.18),(h*.5,0),(h-e*.43,e*.18),(h,e))],m,2)
    def back(w,d,h,m,y,z,r):
        with at(0,y,z+h/2,tilt=90):
            loft([(d*t,w-k,h-k,r-.39*k) for t,k in
                  ((-.5,.23),(-.34,.044),(.03,0),(.354,.052),(.5,.279))],m,3 if h>2 else 2)
    shell,hide,pad,shadow,base,trim=[mat(c) for c in
        ('91553E','B67150','CA8660','70412F','543A31','E7B879')]
    block(1.87,2.24,.243,base,y=.37,r=.168,e=.06)
    block(1.916,2.071,.617,shell,y=.263,z=.146,r=.224,e=.125)
    with at(0,.42,.52,tilt=-21):
        back(1.946,.668,2.645,shell,0,0,.451)
        back(1.722,.512,2.42,hide,-.218,.184,.414)
        back(1.224,.515,1.389,pad,-.381,.392,.331)
        for s in S:
            with at(s*.628,-.425,1.284,lean=s*6):
                back(.434,.536,1.401,hide,0,-.702,.216)
        back(1.449,.402,.891,hide,-.397,1.674,.326)
        back(1.281,.465,.727,pad,-.524,1.75,.289)
        for s in S:
            tube([(.41*s,-.679,1.824),(.436*s,-.758,2.07),(.426*s,-.756,2.275),(.414*s,-.661,2.428)],.014,hide,6)
    box(1.611,1.315,.47,hide,.209,.194,y=-.295,z=.661)
    box(1.419,1.211,.324,pad,.153,.14,y=-.32,z=.847)
    for s in S:
        with at(.858*s,0,0,turn=90):
            slab([(-.943,.583),(-.873,.387),(-.659,.297),(.172,.307),(.614,.409),
                  (.821,.63),(1.043,1.357),(.97,1.581),(.729,1.702),(.264,1.677),
                  (-.412,1.557),(-.753,1.37),(-.908,1.122)],.497,hide,.124)
            with at(y=-s*.189):
                slab([(-.897,.658),(-.809,.498),(-.519,.436),(.312,.517),(.663,.736),
                      (.929,1.397),(.878,1.517),(.678,1.553),(.201,1.497),(-.449,1.359),
                      (-.753,1.167),(-.877,.988)],.185,shell,.065)
            slab([(-.826,.81),(-.517,.83),(-.098,.92),(.368,1.104),(.641,1.274),
                  (.891,1.351),(.861,1.435),(.606,1.374),(.334,1.216),(-.149,1.034),
                  (-.547,.947),(-.842,.923)],.132,trim,.015,-s*.258)
            with at(.02,0,1.337,lean=-10):
                box(1.584,.489,.343,pad,.197,.137)
    # Continuous recessed liners from the calf down into two open foot wells
    box(1.552,.876,.338,hide,.149,.102,y=-1.229,z=.008)
    for s in S:
        block(.469,.681,.159,shadow,s*.349,-1.239,.232,.075,.049,1)
        with at(.349*s,-1.014,.251,tilt=-18):
            block(.47,.312,.674,shadow,r=.145,e=.094,n=2)
    for i in (-1,0,1):
        x=.646*i
        box(.286,.85,.502,pad,.135,.127,x=x,y=-1.236,z=.035)
        with at(x,-1.186,.329,tilt=-21):
            box(.369,.572,.713,hide,.146,.139)
            box(.308,.399,.618,pad,.119,.106,y=-.15,z=.032)
    finish(2.1,3.2,3.2)

def separate_train(parts):
    # home_kit exports a single Main. Preserve its weighted normals and split by face tag.
    source=parts.pop()
    bpy.ops.object.select_all(action='DESELECT')
    for i,name in enumerate(('Track','Car1','Car2','Car3')):
        obj=source.copy()
        obj.data=source.data.copy()
        obj.name=obj.data.name=name
        mesh=bmesh.new()
        mesh.from_mesh(obj.data)
        layer=mesh.faces.layers.int['car']
        bmesh.ops.delete(mesh,geom=[f for f in mesh.faces if f[layer]!=i],context='FACES')
        mesh.to_mesh(obj.data)
        mesh.free()
        scene.collection.objects.link(obj)
        obj.select_set(True)
        parts.append(obj)
    bpy.data.objects.remove(source,do_unlink=True)
    bpy.ops.export_scene.gltf(filepath=str(root/'shop3d/models/homes/toy_train.glb'),
        use_selection=True,export_apply=True,export_yup=True,export_texcoords=False,export_vertex_color='NONE')

def views():
    scene.render.engine='CYCLES'
    scene.cycles.samples,scene.cycles.use_denoising=5,True
    scene.render.resolution_x,scene.render.resolution_y=1650,430
    scene.view_settings.view_transform='Standard'
    world=scene.world=bpy.data.worlds.new('world')
    world.use_nodes=True
    bg=next(n for n in world.node_tree.nodes if n.type=='BACKGROUND')
    bg.inputs[0].default_value,bg.inputs[1].default_value=(.97,.95,.93,1),.89
    sun=bpy.data.objects.new('sun',bpy.data.lights.new('sun','SUN'))
    scene.collection.objects.link(sun)
    sun.data.energy,sun.data.angle=2,.43
    cam=scene.camera=bpy.data.objects.new('cam',bpy.data.cameras.new('cam'))
    scene.collection.objects.link(cam)
    cam.data.type,cam.data.ortho_scale='ORTHO',18.5
    for label,vec in [('front',(0,-1,0)),('iso',(.7,-1,.69)),('back',(0,1,0))]:
        q=(-Vector(vec)).to_track_quat('-Z','Y')
        cam.location,cam.rotation_euler=q @ Vector((0,0,20)),q.to_euler()
        sun.rotation_euler=Vector((.47,-vec[1]*.65,-1)).to_track_quat('-Z','Y').to_euler()
        for i,(parts,lo,hi) in enumerate(H._made):
            for obj in parts:
                obj.location=q @ Vector(((i-2)*3.65,0,0))-(Vector(lo)+Vector(hi))*.5
        scene.render.filepath=str(root/'.godot'/('home_cozy_b_'+label+'.png'))
        bpy.ops.render.render(write_still=True)

preview='views' in sys.argv
if preview: sys.argv.remove('views')
run()
for parts,lo,hi in H._made:
    if parts[0].name=='toy_trainMain': separate_train(parts)
if preview: views()
