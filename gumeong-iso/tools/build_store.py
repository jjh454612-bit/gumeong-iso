from pathlib import Path
import bpy as b, bmesh
from mathutils import Vector, Matrix
from math import pi
import sys

b.ops.wm.read_factory_settings(use_empty=True)
root=Path(__file__).resolve().parents[1]
dest=root/'shop3d/models/store'
dest.mkdir(exist_ok=True)
out=root/'outputs'
scene=b.context.scene
white='FFF9EC'
wall='EAE4D8'
mint='A3D6C3'
trim='75AC9F'
steel='C6D2CE'
shadow='45635F'
light='FFF6CB'
tube='FAFFFF'
glass='A4DFDD'
parts=[]
groups={}
def box(x,y,z,w,d,h,c=white,r=.015,a=0):
    mat=b.data.materials.get(c)
    if not mat:
        mat=b.data.materials.new(c)
        mat.use_nodes=True
        s=mat.node_tree.nodes.get('Principled BSDF')
        col=[((k/255+.055)/1.055)**2.4 for k in bytes.fromhex(c)]+[1]
        s.inputs['Base Color'].default_value=col
        s.inputs['Roughness'].default_value=.55
        if c==glass:
            s.inputs['Alpha'].default_value=.16
            mat.surface_render_method='BLENDED'
            col[3]=.16
        if c in (tube,light):
            s.inputs['Emission Color'].default_value=col
            s.inputs['Emission Strength'].default_value=3 if c==tube else 1.4
        mat.diffuse_color=col
    m=bmesh.new()
    bmesh.ops.create_cube(m,size=1,matrix=Matrix.Diagonal(Vector((w,d,h,1))))
    if r>=.1:
        from math import sin, cos
        m.clear()
        rings=[]
        for height in (-h/2,h/2):
            ring=[]
            for k,(sx,sy) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]):
                for j in range(7):
                    angle=(k+j/6)*pi/2
                    ring.append(m.verts.new((sx*(w/2-r)+r*cos(angle),sy*(d/2-r)+r*sin(angle),height)))
            rings.append(ring)
        lo,hi=rings
        m.faces.new(lo[::-1])
        m.faces.new(hi)
        for i in range(len(lo)):
            m.faces.new((lo[i-1],lo[i],hi[i],hi[i-1]))
    elif r:
        edges=[e for e in m.edges if r<.1 or abs((e.verts[0].co-e.verts[1].co).z)>.001]
        bmesh.ops.bevel(m,geom=edges+list(m.verts),offset=min(r,min(w,d,h if r<.1 else 100)*.45),segments=5 if r>=.1 else 2,affect='EDGES')
    m.transform(Matrix.Translation((x,y,z))@Matrix.Rotation(a,4,'X'))
    data=b.data.meshes.new('부품')
    m.to_mesh(data)
    m.free()
    o=b.data.objects.new('부품',data)
    scene.collection.objects.link(o)
    data.materials.append(mat)
    parts.append(o)
def finish(name):
    b.ops.object.select_all(action='DESELECT')
    for o in parts:o.select_set(True)
    o=parts[0]
    b.context.view_layer.objects.active=o
    b.ops.object.join()
    o.name=o.data.name=name
    parts.clear()
    return o
def save(name,*objs):
    groups[name]=objs
    b.ops.object.select_all(action='DESELECT')
    for o in objs:o.select_set(True)
    b.ops.export_scene.gltf(filepath=str(dest/(name+'.glb')),use_selection=True,export_cameras=False)
def tags(prefix,levels,y,n,pitch):
    for j,z in enumerate(levels):
        for i in range(n):
            o=b.data.objects.new(f'{prefix}_{j+1}_{i+1}',None)
            scene.collection.objects.link(o)
            o.location=((i-(n-1)/2)*pitch,y,z)
            o.empty_display_size=.055
            yield o

box(0,0,-.19,12.5,12.5,.28,steel,.04)
for x in range(12):
    for y in range(12):box(x-5.5,y-5.5,-.05,.989,.989,.1,'E3E1DB' if (x+y)%2 else 'DFDDD6',.006)
game='--expanded' in sys.argv
layers= [(2.45,4.9,.46,wall),(.63,1.26,.51,mint),(.11,.22,.56,trim),(1.3,.14,.56,trim),(4.19,.14,.56,mint)]
if game:
    # 확장 매장의 하단 몰딩은 외벽 벽돌 마감 아래에 둔다.
    layers=[(z*.86,h*.86,t,c) if z<2 else (z,h,t,c) for z,h,t,c in layers]
for z,h,t,c in layers:
    box(0,6,z,12.46,t,h,c)
    box(6,0,z,t,12,h,c)
    for x,y in [(-6,6),(0,6),(6,6),(6,0),(6,-6),(-6,-6)]:
        if game and (x==0 or y==0):
            continue
        w=t+.19
        if game and y==-6:
            # 유리 양끝의 액자를 가리지 않게 전면 기둥 바깥선만 유지한다.
            w=t/2+.095+.105
            x+=(t+.19-w)/2*(1 if x>0 else -1)
        box(x,y,z,w,t+.19,h+.012,c)
walls=finish('바닥과벽')
if game:
    # 출입구를 원점에 유지하고 양쪽 벽의 안쪽 면을 게임 격자에 맞춘다.
    cell=21.6/7
    width,depth=8*cell,9*cell
    # 외벽과 기둥 두께는 유지하고 안쪽 경계(±5.72) 사이만 줄인다.
    sx,sy=9*cell/11.44,11*cell/11.44
    def fit(u,length,scale):
        inside=max(-5.72,min(5.72,u))
        return inside*length/11.44+(u-inside)*scale
    cx,cy=cell/2,cell
    for v in walls.data.vertices:
        v.co.x=cx-fit(v.co.x,width,sx)
        v.co.y=cy+fit(v.co.y,depth,sy)
    walls.data.flip_normals()
    for z,h,t,c in layers:
        box(cx+fit(6,width,sx),cy,z,t*sx,depth,h,c)
    right_wall=finish('오른벽')
for side in (-1,1):
    x=3.7*side
    box(x,-6,.31,4.1,.38,.62)
    box(x,-6,1.95,4.1,.044,2.6,glass)
    for z in (.66,3.26):box(x,-6,z,4.2,.19,.13,trim)
    box(side*1.66,-6,1.96,.15,.24,3.92,trim)
    box(side*3.7,-6,3.61,4.05,.05,.56,glass)
box(0,-6,3.27,3.3,.23,.16,trim)
box(0,-6,3.61,3.2,.05,.51,glass)
box(0,-6,.018,3.26,.39,.036,steel)
sign_start=len(parts)
box(0,-6.28,4.38,12.72,.53,1.35,mint,.045)
for side in (-1,1):
    for z,h in [(3.91,.095),(4.15,.12),(4.78,.19)]:
        box(side*4.4,-6.56,z,3.79,.055,h,light)
box(0,-6.56,4.38,5.02,.1,1.17,white)
box(0,-6.62,4.38,4.89,.05,1.07,light)
if game:
    shift=fit(6,depth,sy)-cy-6
    for i,part in enumerate(parts):
        edge=6 if i>=sign_start else 5.8
        for v in part.data.vertices:
            x=v.co.x
            if abs(x)>1.8:
                end=fit(6,width,sx)+(cx if x>0 else -cx)
                v.co.x=(1 if x>0 else -1)*(1.8+(abs(x)-1.8)*(end-1.8)/(edge-1.8))
            v.co.y-=shift
            if i>=sign_start and v.co.y < -6.3-shift:
                v.co.y-=.66
front=finish('통유리와간판')
doors=[]
for side,name in [(-1,'왼문'),(1,'오른문')]:
    x=side*.8
    box(x,-5.78,1.62,1.5,.04,3.02,glass)
    for z in (.1,3.15):box(x,-5.78,z,1.59,.14,.12,trim)
    for dx in (-.74,.74):box(x+dx,-5.78,1.62,.105,.14,3.04,trim)
    doors.append(finish(name))
if game:
    for door in doors:
        for v in door.data.vertices:v.co.y-=shift
    for obj in [walls,right_wall,front,*doors]:
        for v in obj.data.vertices:v.co.z*=1.25
    save('확장매장',walls,right_wall,front,*doors)
    sys.exit(0)
box(0,0,4.78,11.8,.15,.18)
for y in (-3,3):
    box(0,y,4.78,11.8,.22,.22)
    for x in (-2.95,2.95):
        for dx in (-1.12,1.12):box(x+dx,y,4.51,.07,.07,.44,steel)
        box(x,y,4.33,3.24,.36,.16,steel,.045)
        box(x,y,4.21,2.97,.23,.12,tube,.05)
save('매장',walls,front,*doors,finish('형광등'))

for z,w,d,h,c in [(.07,2.8,1.32,.14,steel),(.79,2.94,1.44,1.31,mint),(1.06,2.98,1.49,.15,white),(1.47,3,1.52,.15,white)]:
    box(0,.15,z,w,d,h,c,.21)
box(0,-.55,.836,1.15,.16,1.18,steel)
for x in (-.56,.56):box(x,-.75,.835,.08,.46,1.19,white,.035)
for z in (.32,.69,1.06):
    box(0,-.78,z-.04,1.06,.4,.08,white)
    box(0,-.983,z-.018,1.05,.03,.083,mint)
    for x in (-.34,0,.34):box(x,-1.002,z-.018,.17,.012,.055)
box(.83,.13,1.7,.93,.76,.31,steel,.055)
box(.83,.13,1.89,.83,.68,.13,white,.04)
box(.83,.19,2.03,.19,.23,.26,steel)
box(.83,.18,2.25,.73,.105,.47,white,.032,-.25)
box(.83,.241,2.265,.62,.02,.36,shadow,.01,-.25)
box(1.18,-.1,2.03,.058,.068,.3,steel)
box(1.18,-.1,2.18,.36,.1,.2,white)
box(1.18,-.154,2.18,.31,.02,.14,shadow)
box(-.27,0,1.575,.55,.36,.06,steel,.028)
box(.25,-.37,1.62,.28,.35,.13,steel,.022,.26)
box(.25,-.295,1.715,.22,.12,.02,shadow,.006,.26)
for i in range(3):
    for j in range(3):box(.18+.07*i,-.48+.052*j,1.669+.014*j,.05,.04,.02,'ED9880' if i==2 else white,.005,.26)
save('계산대',finish('계산대본체'),*tags('계산매대',[.32,.69,1.06],-.79,3,.34))

box(0,.65,2.12,2.12,.18,4.16,steel)
box(0,0,.35,2.13,1.48,.62,mint,.045)
box(0,0,.065,1.96,1.36,.13,shadow)
for i in range(4):
    box(0,-.746,.19+i*.11,1.82,.035,.055,shadow)
    box(0,-.77,.22+i*.11,1.86,.065,.037,trim)
for side in (-1,1):
    box(side*.99,0,2.15,.16,1.46,3.12,mint)
    box(side*.883,-.49,2.13,.046,.05,2.84,tube)
box(0,0,3.97,2.14,1.53,.58,mint,.04)
box(0,-.77,3.97,1.96,.06,.42,light)
levels=[.72,1.46,2.2,2.94]
for z in levels:box(0,.04,z-.04,1.82,1.04,.08)
body=finish('냉장고본체')
box(0,-.75,2.16,1.86,.044,2.96,glass)
for x in (-.99,.99):box(x,-.76,2.16,.14,.14,3.04,trim)
for z in (.68,3.64):box(0,-.76,z,2,.13,.1,trim)
box(-.95,-.87,2.14,.088,.14,.69,mint,.04)
save('음료냉장고',body,finish('냉장고문'),*tags('음료',levels,-.17,5,.34))

box(0,0,.135,2.86,1.37,.27,steel,.028)
box(0,0,1.52,2.79,.1,2.81)
slots=[]
for side,prefix in [(-1,'앞칸'),(1,'뒤칸')]:
    for x in (-1.382,1.382):
        box(x,.067*side,1.54,.095,.08,2.8,steel)
        for i in range(24):box(x,.11*side,.43+.103*i,.029,.01,.059,shadow,.003)
    levels=[.32,1,1.68,2.36]
    for z in levels:
        box(0,.36*side,z-.045,2.76,.62,.09)
        box(0,.661*side,z-.02,2.78,.056,.132,trim)
        box(0,.636*side,z+.122,2.74,.026,.03,steel)
        for x in (-1.355,1.355):box(x,.636*side,z+.07,.026,.026,.13,steel)
        for i in range(5):box((i-2)*.54,.691*side,z-.02,.18,.012,.073)
    slots.extend(tags(prefix,levels,.365*side,5,.54))
save('양면선반',finish('진열대'),*slots)

scene.world=b.data.worlds.new('하늘')
scene.world.color=(.78,.82,.83)
scene.render.engine='CYCLES'
scene.view_settings.exposure=.95
scene.cycles.samples=10
scene.cycles.use_denoising=True
scene.render.resolution_x=1400
scene.render.resolution_y=860
scene.view_settings.view_transform='AgX'
box(0,0,-.39,200,200,.1,'E0E6D9',0)
def lamp(p,power,size):
    b.ops.object.light_add(type='AREA',location=p)
    l=b.context.object
    l.data.energy=power
    l.data.shape='DISK'
    l.data.size=size
    l.rotation_euler=(-Vector(p)).to_track_quat('-Z','Y').to_euler()
lamp((-6,-8,13),1700,8)
lamp((4,4,12),1000,6)
b.ops.object.camera_add()
cam=scene.camera=b.context.object
cam.data.type='ORTHO'
def frame(target,offset,width):
    cam.location=Vector(target)+Vector(offset)
    cam.rotation_euler=(-Vector(offset)).to_track_quat('-Z','Y').to_euler()
    cam.data.ortho_scale=width
def render(name):
    scene.render.filepath=str(out/(name+'.png'))
    b.ops.render.render(write_still=True)
def place(name,x,y):
    for o in groups[name]:o.location+=Vector((x,y,0))
place('계산대',-3,1)
place('음료냉장고',1.75,4.9)
place('양면선반',-.6,-1.25)
frame((0,0,2),(-16,-16,15),24)
b.context.preferences.filepaths.save_version=0
b.ops.wm.save_as_mainfile(filepath=str(out/'편의점.blend'))
render('편의점')
for name in list(groups)[1:]:
    for o in groups[name]:o.hide_render=True
frame((0,0,2),(-16,-16,12),24)
render('빈매장')
for name in list(groups)[1:]:
    for o in groups[name]:o.hide_render=False
for o in groups['매장']:o.hide_render=True
parts[0].location.z=.33
place('계산대',-.6,-1)
place('음료냉장고',-1.75,-4.9)
place('양면선반',4.2,1.25)
frame((0,0,1.8),(-11,-22,10),12.6)
render('편의점가구')


