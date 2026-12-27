import bpy, math, os, sys
from mathutils import Vector
from math import sin,cos,pi
from pathlib import Path
root=Path(__file__).resolve().parents[1]
models=root/'shop3d/models'
scene=bpy.context.scene
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    global scene
    scene=bpy.context.scene

def preview(names,view):
    reset()
    for j,name in enumerate(names):
        before=set(scene.objects)
        bpy.ops.import_scene.gltf(filepath=str(models/(name+'.glb')))
        objs=list(set(scene.objects)-before)
        pts=[o.matrix_world@Vector(p) for o in objs if o.type=='MESH' for p in o.bound_box]
        print(name,[(round(min(p[k] for p in pts),3),round(max(p[k] for p in pts),3)) for k in range(3)])
        for o in objs:
            if not o.parent:
                angle=-2.42 if view=='back' else .85
                u,v=(j%2-.5)*10,(len(names)/4-.5-j//2)*(8.85 if view=="game" else 14)
                o.location+=Vector((u*cos(angle)+v*sin(angle),-u*sin(angle)+v*cos(angle),0))
    bpy.ops.mesh.primitive_plane_add(size=150,location=(0,0,-.01))
    scene.world=bpy.data.worlds.new('sky')
    scene.world.color=(.55,.63,.75)
    for loc,power,size in [((-6,-7,14),2300,9),((5,6,10),1900,7)]:
        bpy.ops.object.light_add(type='AREA',location=loc)
        o=bpy.context.object
        o.data.energy=power
        o.data.size=size
        o.rotation_euler=(-o.location).to_track_quat('-Z','Y').to_euler()
    bpy.ops.object.camera_add()
    cam=scene.camera=bpy.context.object
    cam.data.type='ORTHO'
    cam.data.ortho_scale=21.5
    cam.location=(-30*sin(angle),-30*cos(angle),26 if view=='game' else 13)
    cam.rotation_euler=(-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.location.z+=1.25
    scene.render.engine='CYCLES'
    scene.cycles.samples=6
    scene.cycles.use_denoising=True
    scene.render.resolution_x=1100
    scene.render.resolution_y=365*len(names)//2
    scene.render.filepath=str(root/'.godot'/('lux_cars_'+view+'.png'))
    bpy.ops.render.render(write_still=True)
import bmesh
from mathutils import Matrix
names=['lux_suv_gold','lux_suv_navy','lux_suv_green','lux_sedan_pearl']

def color(hexcode,metal=.35,rough=.24):
    m=bpy.data.materials.new(hexcode)
    m.diffuse_color=tuple((int(hexcode[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1,)
    m.metallic=metal
    m.roughness=rough
    m.use_nodes=True
    m.use_backface_culling=True
    inputs=m.node_tree.nodes.get('Principled BSDF').inputs
    inputs['Base Color'].default_value=m.diffuse_color
    inputs['Metallic'].default_value=metal
    inputs['Roughness'].default_value=rough
    return m

def part(name,origin=(0,0,0)):
    global target,offset
    target=groups.setdefault(name,bmesh.new())
    offset=Vector(origin)
    origins[name]=offset

def solid(coords,faces,mat,r=0,n=3,warp=None):
    bm=bmesh.new()
    vs=[bm.verts.new(v) for v in coords]
    for f in faces: bm.faces.new([vs[i] for i in f])
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    if r:
        bmesh.ops.bevel(bm,geom=list(bm.edges),offset=r,segments=max(1,n-1),affect='EDGES',clamp_overlap=True)
    if mat.name=="181821" and len(coords)==64:
        height=max(v.co.z for v in bm.verts)
        mid=sum(p[2] for p in coords)/len(coords)
        for v in bm.verts:
            v.co.z=mid+(v.co.z-mid)*mid/(height-mid)
    table={v:target.verts.new(Vector(warp(*v.co) if warp else v.co)-offset) for v in bm.verts}
    for f in bm.faces:
        face=target.faces.new([table[v] for v in f.verts])
        face.material_index=palette.index(mat)
        face.smooth=True
    bm.free()

def slab(poly,lo,hi,mat,r=0,n=3,axis=1,warp=None):
    v=[]
    for d in (lo,hi):
        for a,b in poly: v.append((d,a,b) if axis==0 else (a,d,b))
    k=len(poly)
    solid(v,[list(range(k)),list(range(k,2*k))]+[[i,(i+1)%k,(i+1)%k+k,i+k] for i in range(k)],mat,r,n,warp)

def box(x,y,z,l,w,h,m,r=.04,n=3,warp=None):
    slab([(x+i*l/2,z+j*h/2) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]],y-w/2,y+w/2,m,r,n,1,warp)

def rounded(x,y,z,l,w,h,r,m,face=False):
    contour=[]
    for i in range(4):
        for j in range(6):
            a=(i+j/5)*pi/2
            contour.append(((y if face else x)+(1 if i in (0,3) else -1)*((w if face else l)/2-r)+r*cos(a),
                            (z if face else y)+(1 if i<2 else -1)*((h if face else w)/2-r)+r*sin(a)))
    if face:
        slab(contour,x-l/2,x+l/2,m,min(l*.32,.021),2,0)
    else:
        solid([(u,v,z+s*h/2) for s in (-1,1) for u,v in contour],
              [list(range(24)),list(range(24,48))]+[[i,(i+1)%24,(i+1)%24+24,i+24] for i in range(24)],m,min(.103,h*.43),3)

def disc(x,y,z,r,w,m,edge=.025,count=32):
    slab([(x+r*cos(i*2*pi/count),z+r*sin(i*2*pi/count)) for i in range(count)],y-w/2,y+w/2,m,edge,3 if w>.4 else 2)

def build(k):
    global groups,origins,palette
    reset()
    groups,origins={},{}
    sedan=k==3
    H=[3.16,3.26,3.12,2.57][k]
    B=1.64 if sedan else 1.91
    X=4.22 if sedan else 4.04
    A=2.73 if sedan else 2.61
    R=.686 if sedan else .752
    paint=color(['E6BC80','243E76','14604A','FFF4E3'][k],.48)
    base=color('191A24',.45) if not k else paint
    glass=color('203448',.27,.16)
    rubber=color('181821',.03,.53)
    dark=color('101421',.22)
    silver=color('D3E2EE',.69)
    trim=color('F6C578',.62) if k!=1 else silver
    white=color('FFF6DA',.04)
    red=color('EB2840',.18)
    seat=color('C68451',.03,.48)
    palette=list(dict.fromkeys([paint,base,glass,rubber,dark,silver,trim,white,red,seat]))
    part('Body')
    box(0,0,.58,7.58,2.84,.41,dark,.17)
    box(0,0,.57,3.73,3.44,.39,base,.12)
    # Arched end panels and recessed wheel wells
    gap=A-R-.17
    for s in (-1,1):
        x=s*A
        top=B-.17 if not k else B
        arch=[(x+(R+.07)*cos(pi*i/20),R+(R+.07)*sin(pi*i/20)) for i in range(21)]
        poly=[(s*gap,.48),(s*gap,top),(s*X,top),(s*X,.48),(x+s*(R+.07),.48)]
        poly+=(arch if s==1 else arch[::-1])+[(x-s*(R+.07),.48)]
        # Finish the long arch section with a separate rounded nose/tail.
        cap_start=A+R+.095
        poly[2]=(s*(cap_start+.18),top)
        poly[3]=(s*(cap_start+.18),.48)
        slab(poly,-1.69,1.69,base,.05,3)
        rounded(s*(cap_start+X)/2,0,(top+.48)/2,X-cap_start,3.376,top-.48,.243,base)
        if k:
            rounded(s*(X+gap)/2,0,B-.065,X-gap,3.378,.19,.252,paint)
        if k==0: rounded(s*(X+gap)/2,0,B-.12,X-gap,3.37,.28,.34,paint)
        box(x,0,.99,2.14,2.79,1.02,dark,.21)
        for t in (-1,1):
            lip=[(x+r*cos(i*pi/20),R+r*sin(i*pi/20)) for r,seq in [(R+.074,range(21)),(R+.132,range(20,-1,-1))] for i in seq]
            slab(lip,t*1.665,t*1.724,dark if not sedan else silver,.012,2)
        box(s*(X-.102),0,.652,.415,3.32,.375,base,.161,4)
        box(s*(X+.102),0,.611,.078,2.98,.106,silver,.036)
    # Sloping canopy, with different quarter window silhouettes
    front=-1.89 if sedan else -1.99
    rear=2.48 if sedan else 3.48
    ftop=[-1.18,-1.06,-1.24,-.76][k]
    rtop=[3.05,2.91,2.75,1.39][k]
    roof=H-.16
    def taper(x,y,z):
        return x,y*(1-.131*(z-B)/(roof-B)),z
    def screen(x,y,z):
        a=(z-B)/(roof-B)
        return (front+(ftop-front)*a if x<0 else rear+(rtop-rear)*a)+x*.105,y*(1-.131*a),z
    for s in (-1,1):
        box(.5*s,0,(roof+B)/2,.94,3.13,roof-B+.04,glass,.046,3,screen)
    rounded((ftop+rtop)/2,0,H-.135,rtop-ftop+.52,3.01,.27,.433,paint)
    if not sedan:
        rounded(.85,0,H-.009,2.51,2.12,.046,.32,glass)
        for t in (-1,1):
            box(.91,t*1.247,H+.007,3.39,.087,.092,silver if k==1 else trim,.043)
    for t in (-1,1):
        for x1,x2 in [(front,ftop),(rear,rtop)]:
            slab([(x1-.104,B-.03),(x1+.104,B-.03),(x2+.104,roof+.07),(x2-.104,roof+.07)],t*1.443,t*1.636,paint,.046,3,1,taper)
        if not sedan:
            slab([(1.75,B),(rear,B),(rtop,roof),(1.75,roof)],t*1.48,t*1.604,glass,.05,3,1,taper)
            box(1.856,t*1.61,(B+roof)/2,.122,.097,roof-B,paint,.042,3,taper)
        box(.09,t*1.59,(B+roof)/2,.147,.105,roof-B,dark,.04,3,taper)
        box(0,t*1.711,.523,3.65,.086,.117,trim,.041)
        for x in (-.72,1.03):
            box(x,t*.801,.85,1.16,1.11,.32,seat,.145)
            box(x+.51,t*.801,1.29,.31,1.11,.98,seat,.147)
            box(x+.51,t*.801,1.86,.31,.68,.37,seat,.135)
    box(-1.5,0,1.3,.53,2.96,.57,dark,.15)
    box(.2,0,.758,3.9,3.12,.18,dark,.07)
    box(1.93,0,1.18,.39,3.02,.89,dark,.11)
    for t in (-1,1):
        for back in (False,True):
            a,b=(.11,gap) if back else (-gap,.07)
            if back and t==1: part('RearDoor',(b,1.658,1.2))
            elif not back and t==-1: part('Door',(a,-1.658,1.2))
            else: part('Body')
            center=(a+b)/2
            box(center,t*1.593,(.656+B)/2,b-a-.012,.207,B-.656,base,.074)
            box(center,t*1.699,B-.149,b-a-.01,.047,.069,trim,.022)
            if not k: box(center,t*1.61,B-.066,b-a,.193,.172,paint,.052)
            box(a+.295 if back else b-.306,t*1.739,B-.338,.39,.081,.088,silver,.039)
            left=.103 if back else front+.056
            right=(rear-.035 if sedan else 1.835) if back else .078
            lt=left if back else ftop+.055
            rt=rtop-.027 if sedan and back else right
            outline=[(left,B-.013),(right,B-.013),(rt,roof+.032),(lt,roof+.032)]
            slab(outline,t*1.49,t*1.646,trim if sedan else dark,.061,3,1,taper)
            slab([(left+.132,B+.061),(right-.132,B+.061),(rt-.058,roof-.032),(lt+.058,roof-.032)],t*1.598,t*1.672,glass,.033,3,1,taper)
            if not back:
                box(-1.361,t*1.744,B+.066,.171,.34,.12,dark,.051)
                box(-1.371,t*1.901,B+.153,.328,.36,.219,paint,.105,4)
                box(-1.217,t*1.91,B+.155,.035,.245,.136,silver,.016)
    part('Body')
    # Front fascia
    def badge(points,z,m,d=.05,scale=1,side=-1):
        slab([(a*scale,z+b*scale) for a,b in points],side*(X-.015),side*(X+d),m,.029,3,0)
    shapes=[
        [(-.95,.29),(-.88,-.14),(-.63,-.36),(0,-.42),(.63,-.36),(.88,-.14),(.95,.29),(.79,.39),(0,.31),(-.79,.39)],
        [(-.96,.19),(-.74,-.18),(-.36,-.37),(0,-.395),(.36,-.37),(.74,-.18),(.96,.19),(.75,.38),(.32,.43),(0,.36),(-.32,.43),(-.75,.38)],
        [(-.859,.054),(-.61,-.217),(0,-.473),(.61,-.217),(.859,.054),(.56,.359),(0,.456),(-.56,.359)],
        [(-1.05,.17),(-.69,-.106),(0,-.231),(.69,-.106),(1.05,.17),(.55,.01),(0,-.031),(-.55,.01)]]
    z=.997 if sedan else 1.238
    badge(shapes[k],z,trim)
    badge(shapes[k],z,dark,.075,.853)
    if k==0:
        for i in range(3): box(-X-.087,0,1.055+i*.173,.067,1.175+i*.123,.076,silver,.032)
    if k==1:
        for t in (-1,1):
            for i in range(2):
                y=.24+i*.30
                badge([(t*(y-.08),.23),(t*(y+.015),.23),(t*y*.44,-.18),(t*(y*.44-.075),-.18)],z,silver,.087)
    if k==2:
        badge(shapes[k],z,paint,.085,.64)
        badge(shapes[k],z,dark,.099,.52)
    if sedan:
        box(-X-.02,0,1.319,.132,3.015,.208,trim,.063)
        box(-X-.079,0,1.319,.089,2.922,.111,white,.043)
    for t in (-1,1):
        if k<2:
            w,h=[(.583,.435),(.382,.764)][k]
            for i,m in enumerate((silver,dark,white)):
                rounded(-X+.003-i*.039,1.248*t,1.362,.161,w-.065*i,h-.065*i,min(w,h)*.46-.032*i,m,True)
        if k==2:
            droplet=[(-.277,-.098),(-.17,.08),(.242,.321),(.291,.024),(.194,-.209),(.02,-.266),(-.185,-.235)]
            for i,m in enumerate((trim,dark,white)):
                badge([(t*(1.219+y*(1-i*.16)),v*(1-i*.16)) for y,v in droplet],1.37,m,.075+i*.031)
        for i in range([1,1,2,1][k]):
            w,h=[(.68,.324),(.285,.734),(.29,.38),(.981,.191)][k]
            y=1.51-w/2-i*.345
            rounded(X-.019,t*y,B-.467,.17,w,h,min(w,h)*.428,dark,True)
            rounded(X+.028,t*y,B-.467,.144,w-.063,h-.062,min(w,h)*.428-.031,red,True)
            box(X+.106,t*y,B-.467,.03,w*.57,.042,white,.014)
        box(X+.106,t*1.12,.678,.117,.493,.113,dark,.052)
    box(X+.013,0,B-.204,.076,2.91,.061,trim,.028)
    rounded(X+.021,0,B-.686,.118,1.186,.309,.118,dark,True)
    rounded(X+.061,0,B-.686,.084,.94,.184,.063,trim,True)
    if not sedan: rounded(rtop,0,H-.139,.71,2.828,.171,.258,paint)
    for t in (-1,1):
        for s in (-1,1):
            x=s*A
            part('Wheel'+('Front' if s<0 else 'Rear')+('L' if t<0 else 'R'),(x,t*1.565,R))
            disc(x,t*1.565,R,R,.455,rubber,.118)
            disc(x,t*1.776,R,R*.732,.074,silver)
            disc(x,t*1.811,R,R*.638,.039,dark,.017)
            count=[8,5,6,10][k]
            for j in range(count):
                a=j*2*pi/count
                def rotate(x0,y,z):
                    return x+x0*cos(a)-z*sin(a),y,R+x0*sin(a)+z*cos(a)
                box(.284,t*1.837,0,.415,.071,[.107,.16,.131,.078][k],trim if k==2 else silver,.032,2,rotate)
            disc(x,t*1.854,R,.19,.074,silver,.032,20)
            disc(x,t*1.891,R,.11,.045,trim,.019,16)
    for key,bm in groups.items():
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        assert all(e.is_manifold for e in bm.edges)
        mesh=bpy.data.meshes.new(key)
        for m in palette: mesh.materials.append(m)
        bm.to_mesh(mesh)
        bm.free()
        obj=bpy.data.objects.new(key,mesh)
        scene.collection.objects.link(obj)
        obj.location=origins[key]
        mod=obj.modifiers.new('Normals','WEIGHTED_NORMAL')
        mod.weight=50
    bpy.ops.export_scene.gltf(filepath=str(models/(names[k]+'.glb')),export_apply=True,export_vertex_color='NONE')
    import json,struct
    with open(models/(names[k]+'.glb'),'rb') as f:
        f.seek(12)
        length=struct.unpack('<I',f.read(4))[0]
        f.read(4)
        data=json.loads(f.read(length))
    parts=[p for m in data['meshes'] for p in m['primitives']]
    print(names[k],sum(data['accessors'][p['indices']]['count']//3 for p in parts),len(data['materials']))
    assert sum(data['accessors'][p['indices']]['count'] for p in parts)<=105000 and len(data['materials'])<=10
    assert all('COLOR_0' not in p['attributes'] for p in parts)
    assert {o['name'] for o in data['nodes']}==set(groups)

if '--refs' in sys.argv:
    preview(['luxury_sedan','scarlet_gt'],'game')
else:
    for k in range(4): build(k)
    for view in ['front','back','game']:
        preview(names+['luxury_sedan','merchant_eagle'],view)

