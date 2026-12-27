"""Blender -b -t 6 -P tools/build_vans.py -- render
Blender +X forward, -Y loading side. Door pivots about local Z (Y in Godot).
"""
import bpy,bmesh,sys
from pathlib import Path
from math import *
from mathutils import Vector as V,Matrix
root=Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
R,C,D,K,S,A,H,T,B,U,F,G='dc5034 fff0c8 27303a 141b28 b3c7cd ffa720 fff7dc fd3029 933922 c17a44 e2b680 93adb2'.split()
GLASS='b4e8f2'
mats={}
def material(c):
    if c not in mats:
        m=mats[c]=bpy.data.materials.new(c)
        m.use_nodes=True
        p=m.node_tree.nodes.get('Principled BSDF').inputs
        rgb=[((int(c[i:i+2],16)/255+.055)/1.055)**2.4 for i in (0,2,4)]+[1]
        p['Base Color'].default_value=m.diffuse_color=rgb
        p['Roughness'].default_value=.68 if c in (D,K) else .26
        p['Metallic'].default_value=.5 if c==S else .05
        if c==GLASS:
            p['Alpha'].default_value=.105
            m.surface_render_method='BLENDED'
            m.use_backface_culling=True
        if c in (H,T):
            p['Emission Color'].default_value=rgb
            p['Emission Strength'].default_value=.5
    return mats[c]

def start():
    global vertices,faces,colors,slots
    vertices,faces,colors,slots=[],[],[],[]
def add(v,f,c):
    if c not in slots: slots.append(c)
    i=len(vertices)
    vertices.extend(v)
    faces.extend(tuple(j+i for j in face) for face in f)
    colors.extend([slots.index(c)]*len(f))
def finish(name,door=None):
    me=bpy.data.meshes.new(name)
    me.from_pydata(vertices,[],faces)
    for c in slots: me.materials.append(material(c))
    me.polygons.foreach_set('material_index',colors)
    bm=bmesh.new()
    bm.from_mesh(me)
    assert all(e.is_manifold for e in bm.edges)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    for f in bm.faces: f.smooth=True
    for e in bm.edges: e.smooth=e.calc_face_angle(0)<.75
    bm.to_mesh(me)
    bm.free()
    ob=bpy.data.objects.new(name,me)
    scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active=ob
    ob.select_set(True)
    mod=ob.modifiers.new('Paint','WEIGHTED_NORMAL')
    mod.keep_sharp=True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    if door is not None:
        tris=sum(len(p.vertices)-2 for p in me.polygons)
        door.select_set(True)
        count=6 if name=='delivery_truck' else 4
        tris+=len(door.data.loop_triangles)
        total=tris+count*len(wheel.data.loop_triangles)
        print(name,tris,total,flush=True)
        assert total<=45000
        assert {H,T}<=set(slots) and len(slots)<=13
        assert not any(o.data.color_attributes for o in (ob,door))
        assert all(abs(a-b)<=.2 for a,b in zip(ob.dimensions,(9.911 if count==6 else 7.711,4.051,4.443)))
        bpy.ops.export_scene.gltf(filepath=str(root/('shop3d/models/'+name+'.glb')),use_selection=True,export_vertex_color='NONE')
        door.select_set(False)
    ob.select_set(False)
    return ob

def box(p,size,c,r=.025,n=2,angle=0):
    bm=bmesh.new()
    bmesh.ops.create_cube(bm,size=1,matrix=Matrix.Diagonal((*size,1)))
    if r: bmesh.ops.bevel(bm,geom=list(bm.edges),offset=min(r,min(size)*.49),segments=n,profile=.5,affect='EDGES')
    bm.verts.index_update()
    rot=Matrix.Rotation(angle,3,'Y')
    add([V(p)+rot@v.co for v in bm.verts],[[v.index for v in f.verts] for f in bm.faces],c)
    bm.free()
def loft(rows,c,loop=False):
    l,n=len(rows),len(rows[0])
    f=[]
    for j in range(l if loop else l-1):
        for i in range(n):
            a,b=j*n,((j+1)%l)*n
            k=(i+1)%n
            f.append((a+i,a+k,b+k,b+i))
    if not loop: f.extend([tuple(range(n)),tuple(range((l-1)*n,l*n))])
    add([v for row in rows for v in row],f,c)
def ring(n):
    return [(cos(i*tau/n),sin(i*tau/n)) for i in range(n)]
def pipe(points,r,c,axis=(0,1,0),loop=False,n=6):
    pts=list(map(V,points))
    rows=[]
    for i,p in enumerate(pts):
        t=(pts[(i+1)%len(pts)] if loop or i<len(pts)-1 else p)-(pts[i-1] if loop or i else p)
        a=t.cross(V(axis)).normalized()
        b=t.normalized().cross(a)
        rows.append([p+r*(u*a+v*b) for u,v in ring(n)])
    loft(rows,c,loop)
def rr(x,z,w,h,r,n=5):
    return [(x+sx*(w/2-r)+r*cos(a),z+sz*(h/2-r)+r*sin(a))
        for j,(sx,sz) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1)))
        for i in range(n+1) for a in [(j+i/n)*pi/2]]
def panel(x,y,z,w,h,r,c,d=.04):
    path=rr(x,z,w,h,r)
    loft([[(u,t,v) for u,v in path] for t in (y-d/2,y+d/2)],c)
def rim(x,y,z,w,h,r,c,t=.018):
    pipe([(u,y,v) for u,v in rr(x,z,w,h,r)],t,c,loop=True)
def tire():
    start()
    for s in (-1,1):
        def disk(profile,c,n=24):
            loft([[(r*u,s*y,r*v) for u,v in ring(n)] for r,y in profile],c)
        disk([(.58,0),(.599,.12),(.589,.17),(.55,.21),(.435,.232),(.39,.217)],K)
        disk([(.408,.208),(.408,.238),(.373,.253),(.33,.24)],S)
        disk([(.328,.237),(.328,.249)],D)
        disk([(.265,.244),(.252,.273),(.19,.295)],C,16)
        disk([(.127,.294),(.114,.3195)],S,16)
        for u,v in ring(8):
            loft([[((.29*u+.028*a),s*y,.29*v+.028*b) for a,b in ring(6)] for y in (.245,.262)],S)
    return finish('van_tire')

def arch(x,s):
    # Rolled lip and dark inner liner follow the tire, leaving 4 cm clearance.
    for c,r1,r2,y1,y2 in [(D,.635,.663,1.07,1.687),(R,.66,.728,1.47,1.69),(C,.69,.716,1.68,1.705)]:
        loft([[(x+r*cos(a),s*y,.419+r*sin(a)) for r,y in ((r1,y1),(r2,y1),(r2,y2),(r1,y2))]
            for a in [-.24+i*(pi+.48)/24 for i in range(25)]],c)
def base(x0,x1,axles,s,top):
    # Side skirt with real semicircular wheel openings.
    path=[(x0,top if x0<0 else .53),(x0,.29)]
    for x in axles:
        path.extend([(x-.642,.29)]+[(x-.642*cos(i*pi/24),.419+.642*sin(i*pi/24)) for i in range(25)]+[(x+.642,.29)])
        arch(x,s)
    path.extend([(x1,.29),(x1,top)])
    if x0>0:
        path.extend(reversed(sill))
    loft([[(u,s*y,v) for u,v in path] for y in (1.08,1.525)],R)
    for x in axles:
        if x==axles[0]: box((x-.745,s*1.389,.16),(.068,.49,.506),D)
def nose(big):
    # Bulging front. Fascia inlays use the same surface at every height.
    def surface(y,z):
        return 4.163-.18*(y/1.56)**4-.042*((z-1.24)/.68)**2
    rows=[]
    for z,k in [(.34,.17),(.39,.06),(.49,0),(.95,0),(1.3,0),(1.62,0),(1.73,.035),(1.81,.12),(1.835,.22)]:
        w=1.584-k
        rows.append([(3.53,-w,z)]+[(surface(y,z)-k,y,z) for y in [w*(i/12-1) for i in range(25)]]+[(3.53,w,z)])
    loft(rows,R)
    def badge(y,z,w,h,r,c,off,trim=None):
        pts=rr(y,z,w,h,r)
        def at(u,v,k): return (surface(u,v)+k,u,v)
        # Fan over a curved face with intermediate edge samples.
        border=[]
        for (u,v),(a,b) in zip(pts,pts[1:]+pts[:1]):
            n=ceil(hypot(a-u,b-v)/.14)
            border.extend((u+(a-u)*i/n,v+(b-v)*i/n) for i in range(n))
        loft([[at(u,v,k) for u,v in border] for k in (off-.035,off)],c)
        if trim: pipe([at(u,v,off+.007) for u,v in border],.021,trim,(1,0,0),True)
    top=1.57
    h=.715 if big else .46
    badge(0,top-h/2,1.52 if big else 1.47,h,.14 if big else .215,K,.027,S)
    for j in range(4 if big else 3):
        z=top-.102-j*(.155 if big else .123)
        badge(0,z,1.27 if big else 1.18,.045,.02,S,.052)
    if big:
        badge(0,.682,1.71,.135,.061,D,.033)
    else:
        badge(0,.971,.94,.064,.03,B,.031)
    for s in (-1,1):
        y=1.105*s
        r=.098 if big else .263
        badge(y,top-.275,.656,.55,r,D,.03,C)
        badge(y,1.295,.552,.448,r*.83,S,.051)
        badge(y,1.295,.467,.359,r*.655,H,.075)
        if big: badge(y+s*.103,1.295,.028,.373,.012,D,.093)
        badge(s*1.02,.93,.405,.161,.07,B,.035)
        box((4.136,s*1.02,.93),(.079,.337,.133),A,.033)
    box((4.08,0,.579),(.49,3.24,.45),C,.19,5)
    box((4.306,0,.547),(.075,1.92,.196),D,.037)
    if big:
        for i in range(-5,6): box((4.339,i*.153,.55),(.035,.044,.145),S,.016,1)
    else:
        box((4.339,0,.552),(.026,1.737,.034),S,.012)
    for s in (-1,1):
        box((4.305,s*1.238,.574),(.076,.35,.154),S,.035)
        box((4.34,s*1.238,.574),(.03,.245,.081),C,.015)
    box((4.08,0,.339),(.36,2.96,.087),D,.04)

# Threshold follows the front fender.
sill=[(1.84,.53),(1.92,.55),(1.97,.61),(2.025,.79),(2.11,.947),
      (2.24,1.078),(2.39,1.15),(2.52,1.17)]
hinge=V((3.515,-1.556,1.65))

def cab_door(s):
    outline=[(.835,1.855),(.835,.67),(.85,.61),(.91,.57)]
    outline+=[(x-.022,z+.04) for x,z in sill]
    outline+=[(3.425,1.21),(3.49,1.24),(3.515,1.31),(3.515,1.855)]
    def skin(y,k):
        return [(x+(2.175-x)*k,s*y,z+(1.36-z)*k) for x,z in outline]
    loft([skin(1.333,.03),skin(1.369,0),skin(1.515,0),
          skin(1.55,.016),skin(1.566,.048)],R)
    # Rounded window surround and rubber bead.
    def frame(w,h,r,y):
        return [(x,s*y,z) for x,z in rr(2.175,2.715,w,h,r,4)]
    loft([frame(2.68,1.806,.124,1.36),frame(2.68,1.806,.124,1.505),
          frame(2.638,1.772,.113,1.543),frame(2.435,1.57,.235,1.543),
          frame(2.405,1.54,.22,1.507),frame(2.405,1.54,.22,1.36)],R,True)
    loft([frame(2.43,1.565,.23,1.38),frame(2.43,1.565,.23,1.547),
          frame(2.35,1.485,.19,1.547),frame(2.35,1.485,.19,1.38)],K,True)
    loft([frame(2.38,1.51,.205,y) for y in (1.45,1.466)],GLASS)
    box((1.401,s*1.566,1.047),(1.025,.037,.059),C,.017,1)
    box((1.33,s*1.575,1.55),(.57,.046,.143),B,.022,1)
    box((1.33,s*1.627,1.559),(.504,.108,.092),D,.044,2)
    box((2.17,s*1.326,1.517),(2.49,.098,.527),D,.048,2)
    box((1.427,s*1.326,.988),(.999,.096,.654),D,.047,1)
    box((2.055,s*1.224,1.401),(1.452,.218,.125),K,.059,2)
    box((2.553,s*1.267,1.644),(.573,.052,.158),K,.025,1)
    box((2.557,s*1.222,1.661),(.372,.085,.067),S,.032,1)

def cab(big):
    nose(big)
    # Keep the seat pedestal inside the cab, clear of the side steps.
    box((2.23,0,1.048),(2.91,1.44,.69),D,.09)
    box((2.23,0,.566),(2.91,2.21,.203),D,.045)
    box((3.52,0,1.657),(.76,2.69,.357),D,.14,4)
    box((1.47,0,1.78),(.34,1.39,1.36),D,.155,4)
    box((2,0,1.32),(1.36,1.41,.24),K,.11)
    pipe([(3.156+.153*v,.436*u,1.765+.32*v) for u,v in ring(24)],.043,D,(1,0,0),True)
    box((3.25,0,1.64),(.36,.15,.175),D)
    box((.649,0,2.32),(.31,3.09,3.11),R,.145,4)
    box((.831,0,2.61),(.097,2.73,2.13),D,.046)
    # Windshield surround with a continuous rounded reveal.
    for c,d,x in [(R,.147,3.887),(D,.043,3.952)]:
        loft([[(xx,y,z) for y,z in rr(0,2.752,2.739+2*k,1.899+2*k,.26+k,8)]
              for xx,k in [(x-.094,0),(x+.025,0),(x+.031,d),(x-.094,d)]],c,True)
    for s in (-1,1):
        base(.546,3.68,[2.84],s,1.17)
        box((3.773,s*1.389,2.699),(.321,.333,2.187),R,.146,5)
        box((3.625,s*1.406,2.402),(.18,.266,2.53),R,.052)
        box((.678,s*1.4,1.05),(.26,.28,1.06),R,.046)
        box((1.294,s*1.53,.401),(1.39,.36,.178),C,.065)
        box((1.294,s*1.579,.496),(1.21,.239,.055),D)
        # Recessed step, riser and floor edge.
        box((1.405,s*1.197,.56),(1.24,.485,.117),K,.025)
        box((1.386,s*1.33,.62),(.97,.07,.015),D,.007,1)
        liner=[(1.93,.5)]+sill[2:]+[(3.62,1.17),(3.62,.5)]
        loft([[(x,s*y,z) for x,z in liner] for y in (.68,1.08)],D)
        box((2.998,s*.893,1.048),(1.2,.456,.246),D,.043)
        jamb=[(.812,.53)]+sill+[(3.535,1.17),(3.535,3.64),(.812,3.64)]
        pipe([(x,s*1.416,z) for x,z in jamb],.051,K,loop=True,n=5)
        if s==1: cab_door(s)
        # Mirror, stalk, reflective face.
        pipe([(3.758,s*1.46,2.01),(3.747,s*1.819,2.16),(3.754,s*1.819,2.39)],.054,D,(1,0,0))
        box((3.76,s*1.823,2.38),(.25,.425,.615 if big else .51),D,.118,4)
        box((3.822,s*1.823,2.38),(.188,.421,.591 if big else .491),C,.09,4)
        box((3.634,s*1.823,2.38),(.039,.33,.512 if big else .398),G,.019)
        y=s*.635
        pipe([(4.028,y-.336,1.81),(4.029,y+.083,2.042)],.023,D,(1,0,0))
        pipe([(4.039,y-.407,1.98),(4.039,y+.462,2.103)],.034,K,(1,0,0))
    box((2.297,0,3.819),(3.663,3.309,.362),R,.176,5)
    box((2.287,0,3.914 if big else 3.948),(3.563,3.253,.305 if big else .369),C,.15,6)
    if not big:
        box((.358,0,2.32),(.446,3.077,3.311),R,.191,4)
        box((.36,0,3.891),(.62,3.185,.339),C,.159,4)
        for s in (-1,1): box((.371,s*1.441,.615),(.591,.185,.632),R,.083)
    if big:
        loft([[(x,y,z) for y,z in rr(0,3.993,w,h,h*.454)] for x,w,h in
              [(.477,2.71,.643),(.609,2.941,.704),(1.24,2.925,.679),(2.43,2.72,.443),(3.23,2.41,.161)]],R)
        for y in (-.76,0,.76): box((3.65,y,4.071),(.251,.279,.099),A,.047)
    else:
        for y in (-.86,0,.86): box((2.203,y,4.124),(2.491,.091,.059),C)
def cargo(big):
    x=-2.43 if big else -1.33
    w=4.75 if big else 2.55
    rear=x-w/2-.477
    mid=(rear+.243)/2
    length=.243-rear
    axles=[-4.28,-2.94] if big else [-2.08]
    box((mid,0,2.623),(length,2.75,3.047),C,.266,5)
    box((mid,0,3.757),(length,3.378,.863),C,.297,6)
    box((mid,0,3.486),(length+.013,3.402,.118),R,.058,3)
    box((mid,0,3.586),(length-.066,3.399,.048),F,.023)
    for y in (-.98,-.49,0,.49,.98):
        box((mid,y,4.181),(length-.771,.106,.067),C,.032)
    for s in (-1,1):
        base(rear+.03,.192,axles,s,1.15)
        for a in (x-w/2-.174,x+w/2+.166):
            box((a,s*1.453,2.273),(.317,.448,2.789),C,.147,4)
            box((a,s*1.675,2.309),(.105,.043,2.294),F,.018)
        box((x,s*1.449,1.103),(w+.23,.287,.067),C,.094)
        if s==1:
            box((x,1.464,2.22),(w,.284,2.28),C,.108,3)
            for j in range(1,10): box((x,1.607,3.36-j*.228),(w-.135,.009,.016),F,0)
            box((x,1.612,1.37),(w,.031,.32),R,.015)
            panel(x,1.639,2.37,1.04,.78,.065,U)
            box((x,1.668,2.58),(.2,.03,.35),C,.012)
            box((x,1.647,1.73),(.57,.075,.09),D)
        if big:
            for a in (-1.927,-.258):
                box((a,s*1.369,.581),(.117,.141,.878),D)
            for z in (.288,.634):
                box((-1.055,s*1.57,z),(2.34,.173,.145),S,.053)
                for a in (-1.973,-.158): box((a,s*1.66,z),(.255,.03,.081),A,.012)
        else: box((-.581,s*1.545,.429),(1.482,.175,.193),C,.076)
        for a in (rear+.146,.061): box((a,s*1.601,.614),(.193,.09,.113),A)
    # Twin rear doors and latch hardware.
    box((rear+.029,0,3.828),(.21,2.897,.196),C,.084)
    box((rear,0,2.317),(.209,3.106,2.976),B,.101,4)
    for s in (-1,1):
        y=.733*s
        box((rear-.077,y,2.317),(.182,1.436,2.788),C,.086,4)
        box((rear-.17,y,1.37),(.039,1.438,.299),R,.017)
        for z in (1.643,3.27):
            box((rear-.199,s*1.35,z),(.074,.408,.119),S)
            box((rear-.218,s*1.504,z),(.112,.109,.262),D)
        box((rear-.196,s*.187,2.097),(.084,.12,.451),D)
        box((rear-.244,s*.187,2.097),(.064,.069,.316),S)
        if big:
            box((rear-.19,s*.525,2.34),(.079,.069,2.483),S)
            for z in (1.22,2.03,3.427): box((rear-.231,s*.525,z),(.075,.194,.126),D)
        box((rear-.071,s*1.173,.685),(.295,.716,.416),D,.119,4)
        box((rear-.217,s*1.284,.71),(.09,.347,.233),T,.041,3)
        box((rear-.216,s*.974,.71),(.093,.189,.233),A,.041)
        box((rear-.054,s*1.228,3.892),(.121,.307,.109),T,.05)
    box((rear-.055,0,.391),(.49,3.223,.168),D,.074)
    box((rear-.197,0,.445),(.371,2.898 if big else 1.585,.1),S,.046)
    if big:
        for y in (-.65,.65): box((rear+.026,y,.229),(.662,.177,.187),D)
        box((rear-.203,0,.777),(.156,1.487,.513),S,.057)
        for j in range(3): box((rear-.284,0,.631+j*.14),(.033,1.324,.049),D,.015)
def vehicle(big):
    start()
    cab_door(-1)
    door=finish('Door')
    door.data.transform(Matrix.Translation(-hinge))
    door.location=hinge
    start()
    rear=-5.157 if big else -2.9735
    box(((rear+.86)/2,0,.572),(.86-rear,2.205,.769),D,.131)
    box((2.32,0,.398),(3.26,2.205,.421),D,.075)
    cab(big)
    cargo(big)
    finish('delivery_truck' if big else 'delivery_van',door)
    return door

def mock(big):
    # Recreate dynamic geometry for preview only.
    start()
    x=-2.43 if big else -1.33
    k=4.75/2.55 if big else 1
    box((x,-1.4,2.22),(4.72 if big else 2.52,.07,2.27),'67422e',0)
    box((x,-1.55,2.22),(2.55*k,.09,2.28),C,0)
    for j in range(1,10): box((x,-1.596,3.36-j*.228),(2.48*k,.006,.018),'d6b37f',0)
    box((x,-1.60,1.37),(2.56*k,.022,.32),R,0)
    box((x,-1.61,2.37),(1.04*k,.05,.78),U,0)
    box((x,-1.64,2.58),(.2*k,.04,.35),C,0)
    box((x,-1.64,1.73),(.57*k,.06,.09),D,0)
    for s in (-1,1): box((4.18,s*1.02,.93),(.056,.32,.128),'ffbb18',0)
    finish('Dynamic')
    start()
    box((3.9,0,2.78),(.036,2.55,2.06),'b4e8f2',0)
    finish('Glass')
    material('b4e8f2').node_tree.nodes.get('Principled BSDF').inputs['Alpha'].default_value=.105
    for x in ([-4.28,-2.94,2.84] if big else [-2.08,2.84]):
        for s in (-1,1):
            o=wheel.copy()
            o.hide_render=False
            scene.collection.objects.link(o)
            o.location=(x,s*1.406,.419)
    bpy.ops.import_scene.gltf(filepath=str(root/'shop3d/courier.glb'))
    for o in bpy.context.selected_objects:
        if o.name.startswith('Parcel'): o.hide_render=True
        o.matrix_world=Matrix.Translation((2.08,0,.70))@Matrix.Rotation(pi/2,4,'Z')@Matrix.Scale(.8,4)@o.matrix_world
        if o.name.split('.')[0] in ('Head','Face','Cap'):
            for corner in o.bound_box:
                x,y,z=o.matrix_world@V(corner)
                assert .88<x<3.79 and abs(y)<1.29 and z<3.62
        o.select_set(False)

wheel=tire()
preview='render' in sys.argv
if preview:
    scene.render.engine='CYCLES'
    scene.cycles.use_denoising=True
    scene.view_settings.view_transform='Standard'
    world=scene.world=bpy.data.worlds.new('Sky')
    world.use_nodes=True
    bg=world.node_tree.nodes.get('Background').inputs
    bg[0].default_value=(.78,.85,.98,1)
    bg[1].default_value=.83
    bpy.ops.object.light_add(type='SUN',rotation=(.53,-.36,-.33))
    sun=bpy.context.object.data
    sun.energy=2.32
    sun.angle=.22
    bpy.ops.mesh.primitive_plane_add(size=150,location=(0,0,-.18))
    bpy.context.object.data.materials.append(material('a9b1ba'))
    bpy.ops.object.camera_add()
    cam=scene.camera=bpy.context.object
    cam.data.type='ORTHO'
    scene.render.resolution_x,scene.render.resolution_y=768,576
    scene.cycles.samples=5
    cam.data.ortho_scale=9.2
wheel.hide_render=True
for big in (False,True):
    before=set(scene.objects)
    door=vehicle(big)
    if preview:
        mock(big)
        kind='truck' if big else 'van'
        for view,pos in [('front',(.81,-1,.4)),('rear',(-.85,-1,.43))]:
            cam.rotation_euler=(-V(pos)).to_track_quat('-Z','Y').to_euler()
            cam.location=V((1.95,-1.48,1.94))+V(pos)*17
            for state,angle in [('closed',0),('half',.69),('open',1.38)]:
                door.rotation_euler.z=angle
                scene.render.filepath=str(root/f'.godot/door_{kind}_{view}_{state}.png')
                bpy.ops.render.render(write_still=True)
    for o in set(scene.objects)-before:
        bpy.data.objects.remove(o,do_unlink=True)
