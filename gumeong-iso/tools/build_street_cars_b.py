"""Blender -b -P tools/build_street_cars_b.py [-- roadster limo schoolbus]"""
import bpy, bmesh, runpy, sys, json, struct
from pathlib import Path
from math import *
from mathutils import Vector as V, Matrix as M

root = Path(__file__).resolve().parents[1]
models = root/'shop3d/models'
out = root/'.godot/street'
out.mkdir(exist_ok=True, parents=True)
guest = runpy.run_path(str(root/'tools/build_guest_cars.py'))
g = guest['obj'].__globals__
loft, rounded, ring, join = (guest[k] for k in ('loft','rounded','ring','join'))
K,T,G,S,H,R,A,D = '343136','222126','344050','aaa8a6','fffdee','d8202c','ff9428','726966'
specs = dict(roadster=('df302b',3.68,1.78,.72,-2.19,2.32),
             limo=('82469a',4.27,1.68,.72,-2.93,2.92),
             schoolbus=('ff971f',4.28,1.75,.73,-2.88,2.73))

def solid(rows,c):
    o=g['obj'](loft(rows),'piece',c)
    pieces.append(o)
    return o

def box(x,y,z,l,w,h,c,r=.04,tilt=0):
    bm=bmesh.new()
    bmesh.ops.create_cube(bm,size=1)
    for v in bm.verts: v.co=V((v.co.x*l,v.co.y*w,v.co.z*h))
    if r:
        bmesh.ops.bevel(bm,geom=bm.edges[:],offset=min(r,.48*min(l,w,h)),segments=2 if r>.045 else 1,profile=.5)
    bm.transform(M.Translation((x,y,z))@M.Rotation(tilt,4,'Y'))
    o=g['obj'](bm,'piece',c)
    pieces.append(o)
    return o

def disk(x,y,z,r,depth,c,axis=0,n=16):
    return solid([[(x+d,y+r*cos(a),z+r*sin(a)) if not axis else
                   (x+r*cos(a),y+d,z+r*sin(a)) for a in [tau*i/n for i in range(n)]]
                  for d in (-depth/2,depth/2)],c)

def cut(o,c):
    pieces.remove(c)
    m=o.modifiers.new('well','BOOLEAN')
    m.operation='DIFFERENCE'
    m.solver='EXACT'
    m.object=c
    bpy.context.view_layer.objects.active=o
    bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.data.objects.remove(c,do_unlink=True)

def surface(*objs):
    g['bvh']=g['tree'](objs)

def panel(side,pts,c,offset=.025,depth=.09,step=.36):
    pts=g['dense'](pts,step)
    normal=-g['AX'][side][1]
    # Split the curved surface into strips by clipping the flat polygon first.
    bm=bmesh.new()
    bm.faces.new([bm.verts.new((*p,0)) for p in pts])
    for axis in (0,1):
        lo=min(p[axis] for p in pts)
        hi=max(p[axis] for p in pts)
        n=ceil((hi-lo)/step)
        for i in range(1,n):
            v=V((0,0,0)); v[axis]=1
            bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],
                plane_co=v*(lo+(hi-lo)*i/n),plane_no=v,dist=.0001)
    for v in bm.verts: v.co=g['drop'](side,v.co.x,v.co.y,offset)
    dup=bmesh.ops.extrude_face_region(bm,geom=bm.faces[:]+bm.edges[:]+bm.verts[:],use_keep_orig=True)
    for v in dup['geom']:
        if isinstance(v,bmesh.types.BMVert): v.co-=normal*depth
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    pieces.append(g['obj'](bm,'panel',c))

def rect(a,b,z,t,r=.09,shift=0,end=0):
    return rounded([(a,z),(b,z),(b+end,t),(a+shift,t)],r,3)

def wheel(name,x,s):
    pieces.clear()
    def spin(profile,c,n=24):
        solid([[(r*cos(tau*i/n),s*y,r*sin(tau*i/n)) for i in range(n)] for r,y in profile],c)
    spin([(rad-.1,-.25),(rad-.03,-.22),(rad,-.13),(rad,.14),(rad-.035,.225),
          (rad-.11,.26),(.43,.26),(.39,.21)],T)
    if sport:
        spin([(.45,.21),(.44,.273),(.39,.273),(.365,.231)],S)
        disk(0,s*.226,0,.368,.022,K,1,20)
        for i in range(5):
            a=tau*i/5
            solid([[(r*cos(a)-u*sin(a),s*d,r*sin(a)+u*cos(a))
                    for r,u in ((.07,-.085),(.406,-.056),(.406,.056),(.07,.085))]
                    for d in (.23,.278)],S)
        disk(0,s*.281,0,.145,.048,S,1,12)
        disk(0,s*.309,0,.063,.018,D,1,12)
    else:
        spin([(.41,.20),(.40,.274),(.34,.278),(.32,.253)],S)
        spin([(.32,.25),(.313,.263),(.25,.272)],D)
        spin([(.255,.27),(.23,.30),(.18,.316)],S)
    return join(pieces,name,V((x,s*(W-.23),rad)),False)

def lower():
    profile = ([(-L,1.14),(-3.3,1.382),(-2.55,1.785),(-1,1.93),(1.8,2.03),(3.25,1.94),(L,1.64)]
        if sport else [(-L,1.72),(-3.85,1.94),(-1.9,2.09),(2.8,2.11),(L,2.0)])
    rows=[]
    for i in range(33):
        x=-L*cos(pi*i/32)
        d=L-abs(x)
        w=W-g['corner'](d,.94 if sport else .5)*(.91 if sport else .78)
        hi=g['soft'](profile,x)
        q=g['corner'](d,.22)
        rows.append([(x,a*w,(hi+.39)/2+b*((hi-.39)/2-q*.7)
                     +(.244*abs(a)**3*max(b,0)*g['bump'](x,fw,1.35) if sport else 0))
                     for a,b in ring(28,4.2 if sport else 6)])
    return solid(rows,C)

def arches(o,axles):
    for x in axles:
        for s in (-1,1):
            cut(o,disk(x,s*W,rad,rad+.076,1.27,K,1,32))
            rows=[]
            for i in range(19):
                a=-.21+(pi+.42)*i/18
                rows.append([(x+(rad+r)*cos(a),s*(W+y),rad+(rad+r)*sin(a))
                    for r,y in ((.07,-.24),(.07,.004),(.114,.052),(.19,.008),(.21,-.23))])
            solid(rows,C)

def grille(x,z,w,h):
    if not sport and C==specs['limo'][0]:
        for c,k,d in ((S,0,.082),(T,.077,.109)):
            solid([[(x+u,y,t) for y,t in rect(-w/2+.102+k,w/2-.102-k,z-h/2+k,
                   z+h/2-k,.194,-.102,.102)] for u in (.072,-d)],c)
        for j in (-1,0,1):
            box(x-.119,0,z+j*.157,.046,w-.23+.041*j,.05,S,.018)
        return
    box(x,0,z,.16,w,h,S,.078)
    box(x-.07,0,z,.08,w-.16,h-.14,T,.038)
    for j in (-1,0,1):
        box(x-.119,0,z+j*(h-.13)/4,.046,w-.14,.058,S,.018)

def roadster():
    cut(base,box(.49,0,2.19,3.22,2.93,2.08,K,.46))
    surface(base)
    for s in (-1,1):
        for c,w,h,off in ((S,.373,.458,.043),(H,.307,.376,.073)):
            panel('+z',[( -3.036+w*cos(a),s*(1.145+h*sin(a)*.7+.145*cos(a))) for a in
                [tau*i/20 for i in range(20)]],c,off,.13,.16)
        panel('-x',rect(s*.99,s*1.31,.82,.94,.053),A,.025,.1,.11)
        panel('-x',rect(s*.89,s*1.32,.56,.651,.04),K,.03,.13,.12)
        box(2.94,s*.94,2.145,.19,.17,.56,C,.04,.32)
        box(3.02,s*1.49,2.43,.64,.095,.28,C,.046,-.16)
    panel('-x',rect(-.78,.78,.68,.952,.105,.15,-.15),T,.038,.11,.14)
    box(3.01,0,2.414,.55,3,.135,C,.065,-.12)
    floor=box(.48,0,1.51,3.12,2.83,.68,K,.31)
    box(-.797,0,1.818,.66,2.78,.34,K,.16)
    for s in (-1,1):
        y=s*.678
        # Leave the trim and center console supported between the seat wells.
        cut(floor,box(.52,s*.71,1.87,1.96,1.24,1.0,K,.025))
        box(.53,y,1.50,1.18,1.09,.26,D,.12)
        box(1.064,y,1.805,.46,1.085,.76,K,.21,-.23)
        box(.914,y,1.777,.24,.767,.697,D,.112,-.23)
        box(1.167,y,2.32,.365,.683,.447,K,.166,-.16)
    box(.37,0,1.96,1.42,.259,.27,K,.1)
    disk(-.498,-.68,2.14,.101,.605,K)
    disk(-.245,-.68,2.14,.14,.11,D)
    for a in (0,pi,1.5*pi):
        box(-.245,-.68+.155*cos(a),2.14+.155*sin(a),.071,.09 if sin(a) else .32,.32 if sin(a) else .09,K)
    hoop=solid([[(-.23+.32*r*sin(a)+u,-.68+r*cos(a),2.14+r*sin(a))
        for r,u in ((.264,-.034),(.337,-.034),(.337,.034),(.264,.034))]
        for a in [tau*i/24 for i in range(25)]],K)
    bm=bmesh.new()
    bm.from_mesh(hoop.data)
    bmesh.ops.delete(bm,geom=bm.faces[-2:],context='FACES_ONLY')
    bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=.00001)
    bm.to_mesh(hoop.data)
    bm.free()
    for c,w,z,t,d in ((C,1.511,1.76,2.944,.14),(G,1.397,1.935,2.837,.175)):
        solid([[(-1.207+.606*(h-1.86)+u,y,h)
                for y,h in rect(-w,w,z,t,.186,.199,-.199)] for u in (-d/2,d/2)],c)
def limo():
    rows=[]
    for z in (1.86,2.14,2.72,3.13,3.25,3.33,3.37):
        t=(z-2)/1.37
        d=g['corner'](3.37-z,.24)
        rows.append([(x,y,z) for x,y in rect(-2.25+.987*t+d,3.18-.885*t-d,
            -1.64+.167*t+d,1.64-.167*t-d,.42)])
    rows.append([(x*.8,y*.75,z+.052) for x,y,z in rows[-1]])
    cabin=solid(rows,C)
    surface(cabin)
    for side in ('-y','+y'):
        for a,b,p,q in ((-1.966,-.623,.678,0),(-.434,1.035,0,0),(1.218,2.85,0,-.622)):
            for c,k,d in ((S,0,.024),(G,.047,.045)):
                panel(side,rect(a+k+p*k,b-k+q*k,2.192+k,3.172-k,.094,p*(1-2*k),q*(1-2*k)),c,d)
    for side in ('-x','+x'):
        for c,k,d in ((S,0,.028),(G,.061,.054)):
            panel(side,rect(-1.406+k,1.406-k,2.154+k,3.19-k,.149,.123,-.123),c,d)
    surface(base)
    for s in (-1,1):
        g['line']('+z',[(-4.191,.829*s),(-3.891,.85*s),(-2.14,1.145*s)],.012,K,False,off=.003,step=.09)
    grille(-L-.019,1.277,1.572,.801)
    for s in (-1,1):
        disk(-L+.018,1.199*s,1.37,.303,.213,S,0,20)
        disk(-L-.091,1.199*s,1.37,.239,.067,H,0,20)
        box(-L-.03,1.189*s,.909,.11,.35,.148,A)
        box(-L-.113,.831*s,.632,.234,.171,.603,S,.077)
    for s in (-1,1): box(s*(L-.04),0,.619,.391,3.33,.368,S,.166)

def bus():
    cab=box(1.075,0,2.179,6.41,3.50,3.39,C,.22)
    arches(cab,[rw])
    nose=box(-3.128,0,1.232,2.304,3.49,1.641,C,.237)
    cut(cab,disk(fw,0,rad,rad+.076,4.1,K,1,32))
    arches(nose,[fw])
    box(-3.166,0,1.842,2.347,1.974,.86,C,.234)
    solid([[(x,y,z) for y,z in [(-1.764,3.663),(-1.733,3.945),(-1.633,4.177),
        (-1.442,4.344),(-1.08,4.45),(-.56,4.499),(0,4.516),(.56,4.499),
        (1.08,4.45),(1.442,4.344),(1.633,4.177),(1.733,3.945),(1.764,3.663)]]
        for x in (-2.173,4.307)],C)
    grille(-4.334,1.43,1.536,.827)
    for s in (-1,1):
        disk(-4.259,s*1.245,1.319,.257,.166,S)
        disk(-4.351,s*1.245,1.319,.199,.06,H)
        box(s*4.248,0,.675,.458,3.62,.389,K,.104)
        for x in (-2.148,4.294):
            f=copysign(1,x)
            if s==1: box(x,0,2.988,.139,3.174,1.185,K,.065)
            box(x+.061*f,s*.765,2.988,.079,1.444,1.033,G)
            box(x+.015*f,s*1.116,3.956,.157,.779,.439,K,.075)
            for y,c in ((1.285,R),(.946,A)): disk(x+.109*f,s*y,3.96,.127,.097,c)
        for i in range(4):
            x=-1.282+1.464*i
            box(x,s*1.746,3.016,1.196,.11,1.104,K,.054)
            box(x,s*1.798,3.016,1.078,.05,.984,G,.024)
            box(x,s*1.835,3.008,1.112,.037,.049,S,.012)
        for z in (1.851,2.284): box(1.257,s*1.763,z,5.526,.1,.133,K)
        box(-.075,s*1.745,.537,3.186,.203,.131,K)
        box(-2.169,s*1.878,2.973,.232,.282,.666,K,.091)
        for z in (2.544,3.398):
            box(-2.159,s*1.728,z,.092,.412,.077,K)
            box(-2.159,s*1.886,z+(.09 if z<3 else -.09),.092,.08,.204,K)
        box(4.267,s*1.279,1.416,.111,.486,.609,K)
        for z in (1.285,1.552): box(4.335,s*1.279,z,.066,.39,.216,R)
        box(3.948,s*1.748,1.094,.254,.066,.141,R)
    for z in (1.851,2.284): box(4.271,0,z,.109,3.273,.12,K)

def details():
    surface(base)
    for s,side in ((1,'+y'),(-1,'-y')):
        x=-.919 if sport else -1.754
        z=1.99 if sport else 2.178
        box(x,1.75*s,z,.138,.41,.124,C,.06)
        box(x,1.827*s,z+.127,.288,.387,.304,C,.133)
        box(x+.119,1.827*s,z+.127,.075,.302,.207,G)
        for a in ((.963,) if sport else (-.84,2.087)):
            y=g['drop'](side,a,1.763,0).y
            box(a,y+s*.034,1.763,.367,.112,.109,C if sport else S)
        for a in ((-1.085,1.269) if sport else (-1.944,-.534,1.128,2.233)):
            low=.586 if a<rw-.84 else 1.289
            g['line'](side,[(a,low),(a,1.899)],.012,K,False,off=.004)
        g['line'](side,[(fw+.954,.584),(rw-.954,.584)],.013,K,False,off=.004)
        if sport:
            g['line']('+z',[(-3.409,0),(-3.34,s*.64),(-3.185,s*.798),(-1.269,s*1.079)],.011,K,False,off=.003,step=.107)
        for c,k,off in ((K,0,.033),(R,.047,.065)):
            panel('+x',rect(s*(.852+k),s*(1.424-k),1.164+k,1.526-k,.119),c,off,.14,.127)
    if sport: box(3.626,0,.685,.163,2.264,.267,K,.076)

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    g.update(scene=bpy.context.scene,mats={},S={},parts={'Body':pieces})
    pieces.clear()

pieces=[]
def build(name):
    global C,L,W,rad,fw,rw,sport,base
    reset()
    C,L,W,rad,fw,rw=specs[name]
    sport=name=='roadster'
    g['SHINE'].update({C:(.32,.08),K:(.61,0),T:(.76,0),G:(.18,.13),
        S:(.35,.32),H:(.2,0),R:(.25,0),A:(.35,0),D:(.59,.05)})
    if name=='schoolbus': bus()
    else:
        base=lower()
        arches(base,[fw,rw])
        if sport: roadster()
        else: limo()
        details()
    final=[join(pieces,'Body',V())]
    if name=='limo':
        # Extend only straight sections of the three window bays, clear of handles and pillars.
        bays=((-1.15,.68),(.30,1.72),(1.62,.68))
        half=sum(length for _,length in bays)/2
        for v in final[0].data.vertices:
            if v.co.z>=3.24:  # Keep the rounded roof corners together.
                v.co.x+=copysign(half,v.co.x)
            else:
                v.co.x+=sum(length for cut_x,length in bays if v.co.x>cut_x)-half
        fw-=half
        rw+=half
    for axle,x in [('Front',fw),('Rear',rw)]:
        for suffix,s in [('L',-1),('R',1)]:
            final.append(wheel('Wheel'+axle+suffix,x,s))
    bpy.ops.object.select_all(action='DESELECT')
    for o in final:
        bm=bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=.00001)
        bmesh.ops.triangulate(bm,faces=bm.faces[:])
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
        print('CHECK',o.name,len(bm.faces),sum(not e.is_manifold for e in bm.edges))
        assert all(e.is_manifold and e.is_contiguous for e in bm.edges)
        bm.to_mesh(o.data); bm.free()
        o.select_set(True)
    path=models/('street_'+name+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,
        export_apply=True,export_vertex_color='NONE')
    data=path.read_bytes()
    gl=json.loads(data[20:20+struct.unpack_from('<I',data,12)[0]])
    tri=0
    points=[]
    assert {n['name'] for n in gl['nodes']}=={o.name for o in final}
    for n in gl['nodes']:
        pos=V(n.get('translation',[0]*3))
        for p in gl['meshes'][n['mesh']]['primitives']:
            assert 'COLOR_0' not in p['attributes']
            tri+=gl['accessors'][p['indices']]['count']//3
            attr=gl['accessors'][p['attributes']['POSITION']]
            points.extend(pos+V(attr[k]) for k in ('min','max'))
    dims=[round(max(p[i] for p in points)-min(p[i] for p in points),4) for i in (0,2,1)]
    names=[m['name'] for m in gl['materials']]
    print('RESULT',name,tri,dims,names,min(p.y for p in points))
    assert tri<=16000 and len(names)<=9 and H in names and R in names
    if name=='limo':
        assert abs(dims[0]-12)<.01 and tri<=12820
    else:
        assert dims[0]<=9
    assert dims[1]<=4.061 and dims[2]<=4.6 and abs(min(p.y for p in points))<.0001
def preview(name):
    reset()
    scene=bpy.context.scene
    scene.render.engine='CYCLES'
    scene.cycles.samples=8
    scene.cycles.use_denoising=True
    scene.view_settings.view_transform='Standard'
    scene.world=bpy.data.worlds.new('sky')
    scene.world.use_nodes=True
    scene.world.node_tree.nodes.get('Background').inputs[0].default_value=(.46,.465,.49,1)
    scene.render.film_transparent=True
    cam=bpy.data.objects.new('camera',bpy.data.cameras.new('camera'))
    scene.collection.objects.link(cam)
    scene.camera=cam
    cam.data.type='ORTHO'
    cam.location=(0,0,40)
    for direction,power in (((-4,5,7),1.965),((4,1,2),.42)):
        sun=bpy.data.objects.new('sun',bpy.data.lights.new('sun','SUN'))
        scene.collection.objects.link(sun)
        sun.rotation_euler=(-V(direction)).to_track_quat('-Z','Y').to_euler()
        sun.data.energy=power
        sun.data.angle=.55
    def place(file,x,y,direction,z):
        bpy.ops.import_scene.gltf(filepath=str(models/(file+'.glb')))
        rot=V(direction).to_track_quat('Z','Y').inverted().to_matrix().to_4x4()
        for o in bpy.context.selected_objects:
            o.matrix_world=M.Translation((x,y,0))@rot@M.Translation((0,0,-z))@o.matrix_world
    if name=='together_b':
        for i,file in enumerate(['car_sedan','street_roadster','street_limo','street_schoolbus','car_van']):
            place(file,(i-2)*9.79,0,(-1,-1.08,.64),1.81)
        cam.data.ortho_scale=50
        scene.render.resolution_x,scene.render.resolution_y=1800,320
    else:
        z=2.21 if name=='schoolbus' else 1.55
        for x,y,d in [(-5,3.57,(-1,-1.08,.613)),(5,3.57,(0,-1,.063)),
                      (-5,-3.51,(-1,-.13,.22)),(5,-3.51,(1,-.74,1.035))]:
            place('street_'+name,x,y,d,z)
        cam.data.ortho_scale={'schoolbus':22.6,'limo':26}.get(name,20.5)
        scene.render.resolution_x,scene.render.resolution_y=1040,748
    scene.render.filepath=str(out/(name+'.png'))
    bpy.ops.render.render(write_still=True)

targets=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else list(specs)
for name in targets: build(name)
for name in targets: preview(name)
if all((models/('street_'+n+'.glb')).exists() for n in specs): preview('together_b')

