"""Blender 5, metre units. Local -Y faces the lower landing (+Z in Godot)."""
import bpy as b
from math import atan2, hypot
from pathlib import Path
materials = {}
def box(name, p, size, color, bevel=.05, tilt=0):
    b.ops.mesh.primitive_cube_add(size=1, location=p)
    o=b.context.object
    o.name=name
    o.dimensions=size
    b.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.rotation_euler.x=tilt
    if bevel:
        m=o.modifiers.new('round','BEVEL')
        m.width=bevel
        m.segments=3
    if color not in materials:
        mat=b.data.materials.new(color)
        mat.diffuse_color=[(v/255)**2.2 for v in bytes.fromhex(color)]+[.48 if color==glass else 1]
        if color==glass: mat.surface_render_method='BLENDED'
        materials[color]=mat
    o.data.materials.append(materials[color])
def export(name):
    b.ops.export_scene.gltf(filepath=str(Path(__file__).resolve().parents[1]/'shop3d/models'/(name+'.glb')),export_apply=True)
    b.ops.object.select_all(action='SELECT')
    b.ops.object.delete()
cream,red,steel,black,glass='ffe8be','db5147','bdc8d1','353742','8bd5df'
b.ops.wm.read_factory_settings(use_empty=True)
for s in [-1,1]:
    box('jamb',(s*2.11,0,3.405),(1.58,5.45,6.81),cream,.15)
    box('trim',(s*1.38,-2.78,2.22),(.2,.21,4.44),steel)
    box('doorL' if s<0 else 'doorR',(s*.65,-2.55,2.08),(1.29,.18,4.16),steel)
    box('call',(s*1.74,-2.76,1.92),(.3,.1,.65),black)
    box('light',(s*1.74,-2.83,2),(.17,.05,.17),'ffd258')
    for h in [.44,1.03]:
        box('skirt',(s*2.2,0,h),(1.56,5.63,.32),red if h>1 else steel)
box('back',(0,2.46,3.4),(5.4,.48,6.8),black)
box('lintel',(0,0,5.52),(5.76,5.44,2.56),cream,.1)
box('band',(0,0,5.83),(5.99,5.7,.36),red)
box('crown',(0,0,6.58),(6.05,5.82,.45),cream,.12)
box('display',(0,-2.78,4.99),(1.6,.14,.62),black)
for s in [-1,1]:
    box('indicator',(s*.14,-2.87,5),(.38,.06,.11),'ffd35a')
    b.context.object.rotation_euler.y=s*.65
export('elevator')
angle=atan2(6.81,10)
length=hypot(6.81,10)
for x in [-2.8,0,2.8]:
    for h,w,d,c in [(-.55,.36,1.2,cream),(-.35,.4,.17,red),(.65,.15,1.55,glass),(1.55,.27,.25,black)]:
        box('rail',(x,0,3.405+h),(w,length,d),c,.09,angle)
for s in [-1,1]:
    box('base',(s*1.4,0,2.8),(2.56,length,.55),black,.04,angle)
    box('up' if s<0 else 'down',(s*1.4,-5,-.15),(2.4,.54,.34),'737884',.035)
    box('landing',(0,s*5.51,6.75 if s>0 else -.04),(5.94,1.14,.15),steel)
export('escalator')
