import bpy as b
import math
from pathlib import Path
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.engine='CYCLES'
s.cycles.samples=16
s.render.film_transparent=True
s.render.image_settings.color_mode='RGBA'
s.view_settings.view_transform='Standard'
s.render.resolution_x=s.render.resolution_y=288
s.render.resolution_percentage=100
b.ops.object.camera_add(location=(0,0,300))
s.camera=b.context.object
s.camera.data.type='ORTHO'
s.camera.data.ortho_scale=144

# Rounded, layered enamel with a brown rim like the other menu buttons.
for i,(radius,neck,wing,base,z,dy,color) in enumerate([
 (68,13,26,33,0,-3,'783d21'),(68,13,26,33,3,0,'783d21'),
 (63,10,22,36,6,0,'288884'),(61,10,21,35,9,2,'60dcc1'),
 (58,8,19,35,12,4,'aff7da'),(55,8,18,34,15,2,'64dbbd')]):
    curve=b.data.curves.new('Arrow','CURVE')
    curve.dimensions='2D'
    curve.fill_mode='BOTH'
    curve.bevel_depth=1.2
    curve.bevel_resolution=5
    path=curve.splines.new('POLY')
    points=[]
    for j in range(4):
        for x,y in [(0,radius),(wing,base),(neck,base),(neck,neck),(base,neck),(base,wing)]:
            for _ in range(j): x,y=y,-x
            points.append((x,y,0))
    from mathutils import Vector
    rounded=[]
    for k,v in enumerate(map(Vector,points)):
        a=v+(Vector(points[k-1])-v).normalized()*5
        c=v+(Vector(points[(k+1)%len(points)])-v).normalized()*5
        for step in range(9):
            t=step/8
            rounded.append(a*(1-t)**2+v*2*t*(1-t)+c*t*t)
    path.points.add(len(rounded)-1)
    for p,v in zip(path.points,rounded):
        p.co=(*v,1)
    path.use_cyclic_u=True
    obj=b.data.objects.new('Move',curve)
    s.collection.objects.link(obj)
    obj.location=(0,dy,z)
    mat=b.data.materials.new(color)
    mat.use_nodes=True
    nodes=mat.node_tree.nodes
    glow=nodes.new('ShaderNodeEmission')
    glow.inputs[0].default_value=(*(pow(v/255,2.2) for v in bytes.fromhex(color)),1)
    mat.node_tree.links.new(glow.outputs[0],nodes.get('Material Output').inputs[0])
    curve.materials.append(mat)
s.render.filepath=str(Path('art/blender_ui/menu_decor.png').resolve())
b.ops.render.render(write_still=True)
