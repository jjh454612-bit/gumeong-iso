"""blender -b -P tools/build_aprons.py -- render
Run python tools/apron_sheet.py afterwards for the labelled contact sheet.
"""
import bpy as b
from math import cos, sin, pi, sqrt
from mathutils import Vector
from pathlib import Path
import sys

root = Path(__file__).resolve().parents[1]
models = root / 'shop3d/models'
out = models / 'aprons'
out.mkdir(exist_ok=True)
b.ops.wm.read_factory_settings(use_empty=True)
# Measurements in hundredths of a model unit. Hem, waist, bib, hip radius,
# waist radius, back depth, then front depths at hem / pocket / waist / bib / neck.
fits = {
    'squirrel': (38,72,93,61,65,55, 51,57,60,60,55),
    'rhino':    (38,72,92,64,67,57, 54,59,58,54,48),
    'gibbon':   (38,72,94,63,66,57, 54,60,61,59,54),
    'giraffe':  (38,72,94,61,65,54, 51,59,60,56,49),
    'dog':      (39,72,90,57,60,50, 45,49,51,52,48),
    'gcat':     (38,68,76,74,63,54, 62,58,55,54,49),
    'bear':     (39,72,89,61,62,52, 51,59,59,60,54),
    'elephant': (39,72,92,61,65,55, 51,59,60,57,54),
    'penguin':  (37,71,94,58,62,54, 49,52,55,52,48),
    'rabbit':   (39,72,90,57,60,50, 45,49,51,52,48),
    'lion':     (39,68,86,61,65,54, 51,55,61,69,64),
    'fennec':   (38,71,94,64,67,54, 52,60,64,59,51),
    'arcticfox':(38,71,94,64,67,54, 52,55,56,55,51),
    'hamster':  (39,71,93,60,62,52, 52,55,60,56,52),
    'sheep':    (40,72,86,80,77,67, 71,75,75,68,65),
    'deer':     (39,71,85,59,64,55, 51,55,56,57,58),
    'horse':    (38,71,94,67,68,55, 54,58,59,60,57),
    'tiger':    (39,71,93,59,64,55, 51,55,56,58,55),
    'cheetah':  (39,71,94,59,64,55, 51,55,57,62,58),
    'pig':      (38,71,94,67,68,55, 54,58,59,60,57),
    'otter':    (38,70,79,65,67,55, 54,57,66,70,63),
    'seaotter': (38,70,92,65,67,56, 54,55,57,55,54),
    'hen':      (37,68,80,81,78,68, 72,73,69,67,61),
    'duck':     (36,68,80,61,67,58, 53,55,59,59,60),
    'wdog':     (39,72,94,60,63,52, 52,55,57,57,53),
    'wcat':     (38,72,94,63,65,53, 54,59,63,62,59),
}
blue, edge, pocket, cream, gold = '2266C4','153F91','4798EB','FFF2CE','FFB52F'

def material(c):
    if c not in b.data.materials:
        m=b.data.materials.new(c)
        m.use_nodes=True
        shader=m.node_tree.nodes.get('Principled BSDF')
        shader.inputs['Base Color'].default_value=[((v/255+.055)/1.055)**2.4 for v in bytes.fromhex(c)]+[1]
        shader.inputs['Roughness'].default_value=.82
    return b.data.materials[c]

def make(kind,fit):
    hem,waist,top,hip,width,back,*depth=[v/100 for v in fit]
    verts,faces,colors=[],[],[]
    def grid(n,m,func,color):
        for j in range(m+1):
            for i in range(n+1):
                x,y,z=func(i/n,j/m)
                k=len(verts)
                verts.append((x,-y,z))
                if i and j:
                    faces.append((k-n-2,k-n-1,k,k-1))
                    colors.append(color((i-.5)/n,(j-.5)/m) if callable(color) else color)

    mid=(hem+waist)/2
    levels=[hem,mid,waist,top,1.14]
    def at(t,z,offset=0):
        i=next((i for i in range(4) if z<=levels[i+1]),3)
        f=(z-levels[i])/(levels[i+1]-levels[i])
        d=depth[i]+f*(depth[i+1]-depth[i])
        w=width+(hip-width)*max(0,(waist-z)/(waist-hem))-.12*max(0,z-top)
        return (w+offset)*sin(t),(back+(d-back)*max(0,cos(t))+offset)*cos(t),z

    def skirt(u,v):
        a=2*u-1
        z=hem+(waist-hem)*v+.05*abs(a)**12*(1-v)**6
        return at(a*(1.04+.11*(1-v)),z)
    grid(32,16,skirt,lambda u,v: edge if v<.06 or abs(u-.5)>.48 else blue)
    grid(24,10,lambda u,v:at((2*u-1)*(.85-.34*sqrt(v)),waist+(top-waist)*v),
         lambda u,v:edge if v>.91 else blue)
    grid(80,3,lambda u,v:at(2*pi*u,waist-.033+.066*v,.009),edge)
    for sign in (-1,1):
        grid(5,10,lambda u,v:at(sign*(.38+.34*v)+(u-.5)*.145,top-.06+(1.14-top+.06)*v,.008+(.032 if kind=="squirrel" else .019 if kind in ("cheetah","tiger") else -.006 if kind in ("horse","pig","wcat") else -.014)*sin(pi*v)**2),blue)
    def dot(t,z,r,h,c,off):
        x,y,_=at(t,z,off)
        grid(12,8,lambda u,v:(x+r*sin(2*pi*u)*sin(pi*v),y+.014*cos(2*pi*u)*sin(pi*v),z-h*cos(pi*v)),c)
    for sign in (-1,1):
        dot(sign*.39,top-.044,.032,.032,gold,.022)
    def pouch(u,v):
        a=2*u-1
        z=mid-.092+.19*v+.045*abs(a)**5*(1-v)**3
        return at(a*.34,z,.012+.021*(1-a*a)*v)
    grid(18,9,pouch,lambda u,v:cream if v>.89 else pocket)
    dot(0,mid-.022,.049,.033,cream,.033)
    for i in (-1,0,1):
        dot(.077*i,mid+.037-.017*abs(i),.017,.019,cream,.037)
    mesh=b.data.meshes.new(kind)
    mesh.from_pydata(verts,[],faces)
    palette=list(dict.fromkeys(colors))
    for c in palette: mesh.materials.append(material(c))
    mesh.polygons.foreach_set('material_index',[palette.index(c) for c in colors])
    mesh.shade_smooth()
    mesh.update()
    obj=b.data.objects.new('WorkApron',mesh)
    b.context.collection.objects.link(obj)
    obj.select_set(True)
    b.context.view_layer.objects.active=obj
    shell=obj.modifiers.new('Fabric','SOLIDIFY')
    shell.thickness=.007
    shell.offset=1
    b.ops.export_scene.gltf(filepath=str(out/(kind+'.glb')),use_selection=True,export_apply=True,
                            export_format='GLB',export_animations=False,export_texcoords=False)
    b.data.objects.remove(obj,do_unlink=True)

for kind,fit in fits.items():
    if 'animals4' in sys.argv and kind not in ('squirrel','rhino','gibbon','giraffe'):
        continue
    make(kind,fit)

if 'render' in sys.argv:
    for i,kind in enumerate(fits):
        for path in (models,out):
            b.ops.import_scene.gltf(filepath=str(path/(kind+'.glb')))
            for obj in list(b.context.selected_objects):
                for j,angle in enumerate((0,pi/2)):
                    copy=obj.copy()
                    copy.rotation_mode='XYZ'
                    copy.rotation_euler.z+=angle
                    copy.location=Vector(((2*(i%4)+j-3.5)*3.4,0,(2.5-i//4)*4.2-1.75))
                    from mathutils import Matrix
                    copy.location+=Matrix.Rotation(angle,3,'Z')@obj.location
                    b.context.collection.objects.link(copy)
                b.data.objects.remove(obj,do_unlink=True)
    s=b.context.scene
    s.world=b.data.worlds.new('studio')
    s.world.color=(.68,.69,.74)
    for pos,power in [((-4,-5,7),2.15),((4,-3,3),1.05),((1,3,4),2.45)]:
        b.ops.object.light_add(type='SUN',location=pos)
        sun=b.context.object
        sun.data.energy=power
        sun.data.angle=.45
        sun.rotation_euler=(-Vector(pos)).to_track_quat('-Z','Y').to_euler()
    b.ops.object.camera_add(location=(0,-40,0),rotation=(pi/2,0,0))
    s.camera=b.context.object
    s.camera.data.type='ORTHO'
    s.camera.data.ortho_scale=27.2
    s.render.engine='CYCLES'
    s.cycles.samples=10 if 'final' in sys.argv else 3
    s.cycles.use_denoising=True
    scale=140 if 'final' in sys.argv else 80
    s.render.resolution_x=round(27.2*scale)
    s.render.resolution_y=round(25.2*scale)
    s.render.resolution_percentage=100
    s.render.film_transparent=True
    s.view_settings.view_transform='Standard'
    s.render.filepath=str(root/'.godot/apron_views.png')
    b.ops.render.render(write_still=True)



