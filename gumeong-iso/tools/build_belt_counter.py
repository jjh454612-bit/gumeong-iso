"""Blender 5.0 -b -P tools/build_belt_counter.py. Blender +Y faces the cashier."""
from pathlib import Path
from math import pi, sin, cos
import bpy
from mathutils import Vector, Matrix
from mathutils.geometry import tessellate_polygon

root = Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
H = 1.545
cream, red, gold = 'FFF9EC', 'CC4536', 'FFBD41'
dark, black, gray, silver = '34343C', '171C23', '535960', 'B9C1C5'
glass, light, blue = '263845', 'E3F5FD', '79AFBF'
verts, faces, colors = [], [], []
lookup = {}


def face(points, color):
    ids = []
    for p in points:
        key = tuple(round(a, 6) for a in p)
        if key not in lookup:
            lookup[key] = len(verts)
            verts.append(key)
        ids.append(lookup[key])
    faces.append(ids)
    colors.append(color)


def strip(a, b, color):
    for i in range(len(a)):
        face([a[i-1], a[i], b[i], b[i-1]], color)


def arc(x, y, r, quadrant, n=4, direction=1):
    angles = [(quadrant + direction*i/n)*pi/2 for i in range(n+1)]
    return [(x+r*cos(t), y+r*sin(t)) for t in angles]


def rect(x, y, w, d, r, n=3):
    a, b = w/2-r, d/2-r
    if not r:
        return [(x-a,y-b), (x+a,y-b), (x+a,y+b), (x-a,y+b)]
    return (arc(x-a,y-b,r,2,n) + arc(x+a,y-b,r,3,n)
            + arc(x+a,y+b,r,0,n) + arc(x-a,y+b,r,1,n))


def level(path, h):
    return [(x,y,h) for x,y in path]


def outline(offset, rail=False):
    r = .29-offset
    path = (arc(-1.17,.86,r,0) + arc(-2.36,.86,r,1)
            + arc(-2.36,-.86,r,2) + arc(2.36,-.86,r,3)
            + arc(2.36,.86,r,0) + arc(1.17,.86,r,1))
    # Start at the inside edge of the left wing.
    if rail:
        return [(-.88-offset,.57)] + path + [(.88+offset,.57)]
    return path + arc(.80,.48,.08+offset,0,3,-1) + arc(-.80,.48,.08+offset,3,3,-1)


# A continuous shell from the open floor to the work surface.
profile = [(0,.066),(.024,.045),(.204,.045),(.23,.072),(.23,.095),
           (H-.34,.095),(H-.34,.026),(H-.315,0),(H-.19,0),
           (H-.174,.017),(H-.068,.017),(H-.051,0),(H-.018,0),(H,.018)]
rings = [level(outline(o),z) for z,o in profile]
for i,(a,b) in enumerate(zip(rings,rings[1:])):
    for j in range(len(a)):
        color = cream if i==4 or (i>=5 and j>=30) else gold if i==9 else red
        face([a[j-1],a[j],b[j],b[j-1]],color)

# Raised lip follows the perimeter but stops short of the cash drawer.
def lip(t,z):
    return level(outline(t,True)+outline(.15-t,True)[::-1],z)


low, mid, high = lip(.022,H-.026), lip(.022,H+.078), lip(.042,H+.098)
strip(low,mid,red)
strip(mid,high,red)
half = len(high)//2
for i in range(1,half):
    face([high[i-1],high[i],high[-1-i],high[-i]],red)

tray = level(rect(1.71,0,1.42,1.88,.19,5),H)
well = level(rect(-1.47,-.203,1.92,1.10,.075),H)
# Triangulate the deck with actual openings for both recesses.
paths = [rings[-1], tray[::-1], well[::-1]]
points = sum(paths,[])
for tri in tessellate_polygon([[Vector(p) for p in path] for path in paths]):
    a,b,c = [Vector(points[i]) for i in tri]
    face([a,b,c] if (b-a).cross(c-a).z>0 else [a,c,b],cream)

for inset,drop in [(.023,.018),(.077,.316),(.112,.354),(.151,.369)]:
    inner = level(rect(1.71,0,1.42-2*inset,1.88-2*inset,.19-inset*.77,5),H-drop)
    strip(tray,inner,'F3E3C9' if drop>.02 else cream)
    tray = inner
face(tray,'FAEDD7')
base = level(rect(-1.47,-.203,1.92,1.10,.075),H-.145)
strip(well,base,'D2C4AC')
face(base,black)


def slab(x,y,z,w,d,h,r,color,transform=None,bottom=False,n=2):
    path = rect(x,y,w,d,r,n)
    a,b = level(path,z),level(path,z+h)
    if transform is not None:
        a,b = [[transform @ Vector(p) for p in ring] for ring in (a,b)]
    strip(a,b,color)
    face(b,color)
    if bottom:
        face(a[::-1],color)


def post(x,y,z,r,h,color,n=12):
    path = arc(x,y,r,0,n,4)[:-1]
    a,b = level(path,z),level(path,z+h)
    strip(a,b,color)
    face(b,color)


def panel(x,y,z,angle):
    return Matrix.Translation((x,y,z)) @ Matrix.Rotation(angle,4,'X')


# Belt wraps around the two exposed silver roller ends.
for x in (-2.32,-.62):
    roller = panel(x,-.203,H-.074,-pi/2)
    a,b = [level(arc(0,0,.089,0,12,4)[:-1],z) for z in (-.53,.53)]
    a,b = [[roller @ Vector(p) for p in ring] for ring in (a,b)]
    strip(a,b,silver)
    face(a[::-1],gray)
    face(b,gray)
belt = arc(.85,0,.099,3,6,2)+arc(-.85,0,.099,1,6,2)
frame = panel(-1.47,-.203,H-.074,-pi/2)
a,b = [[frame @ Vector(p) for p in level(belt,z)] for z in (-.445,.445)]
strip(a,b,'303036')
face(a[::-1],dark)
face(b,dark)
slab(-1.56,.397,H-.018,1.22,.076,.115,.026,gray)
for x in (-1.16,1.16):
    slab(x,-1.056,.229,.017,.026,H-.567,0,'C9B9A1')

# Brushed surround and scanner window.
slab(.16,-.045,H-.015,.835,.776,.044,.038,silver)
slab(.16,-.045,H+.016,.445,.406,.027,.017,black)
slab(.16,-.045,H+.030,.386,.347,.026,0,glass)
face([(-.01,-.199,H+.068),(.074,-.199,H+.068),(.322,.107,H+.068),
      (.238,.107,H+.068)],'4C626F')
drawer = panel(.095,.375,H-.188,-pi/2)
slab(0,0,-.026,1.03,.248,.074,.029,dark,drawer)
slab(0,-.038,.038,.876,.023,.023,0,black,drawer)
slab(0,.058,.036,.066,.066,.031,.029,silver,drawer)
slab(0,.058,.055,.013,.032,.026,0,black,drawer)

# POS facing Blender +Y. Local negative Y is the top of the screen.
slab(-.06,-.698,H-.016,.43,.32,.072,.045,dark)
slab(-.06,-.737,H+.038,.202,.139,.463,.021,gray)
slab(-.06,-.691,H+.352,.342,.188,.213,.03,dark,bottom=True)
pos = panel(-.06,-.582,H+.531,-1.285)
slab(0,0,-.071,.936,.687,.142,.074,dark,pos,True,4)
slab(0,0,.058,.816,.562,.03,.034,light,pos)
slab(0,-.218,.077,.782,.068,.025,0,'5984A2',pos)
slab(.209,.038,.078,.286,.356,.024,.018,'B6DCE8',pos)
slab(.209,-.026,.091,.115,.115,.025,.054,blue,pos)
slab(.209,.113,.091,.204,.113,.025,.041,blue,pos)
for i,w in enumerate((.355,.293,.208)):
    slab(-.015-w/2,-.114+i*.075,.077,w,.03,.025,0,blue,pos)
for x,c in [(-.298,'EEAE66'),(-.126,'6597B5')]:
    slab(x,.171,.077,.144,.079,.025,.011,c,pos)

# Card terminal facing the customer.
post(-.93,-.878,H-.016,.111,.069,dark)
post(-.93,-.878,H+.036,.075,.257,gray)
card = panel(-.93,-.875,H+.319,.78)
slab(0,0,-.069,.398,.533,.138,.05,dark,card,True,3)
slab(0,.107,.057,.317,.211,.027,.019,black,card)
slab(0,.107,.073,.266,.16,.025,.012,'A4DFDD',card)
for j in range(3):
    for i in range(3):
        color = 'A9ADAF' if j<2 else [red,gold,'52AC58'][i]
        slab((i-1)*.103,-.052-j*.066,.058,.081,.046,.031,0,color,card)

mesh = bpy.data.meshes.new('BeltCounter')
mesh.from_pydata(verts,[],faces)
mesh.update()
obj = bpy.data.objects.new(mesh.name,mesh)
scene.collection.objects.link(obj)
palette = list(dict.fromkeys(colors))
img = bpy.data.images.new('CounterPalette',len(palette)*4,4)
img.pixels = sum([([int(c[i:i+2],16)/255 for i in (0,2,4)]+[1])*4 for c in palette],[])*4
img.pack()
mat = bpy.data.materials.new('Counter')
mat.use_nodes = True
mat.use_backface_culling = True
tree = mat.node_tree
shader = next(n for n in tree.nodes if n.type=='BSDF_PRINCIPLED')
shader.inputs['Roughness'].default_value = .53
tex = tree.nodes.new('ShaderNodeTexImage')
tex.image = img
tex.interpolation = 'Closest'
tree.links.new(tex.outputs[0],shader.inputs['Base Color'])
mesh.materials.append(mat)
uv = mesh.uv_layers.new(name='UVMap')
for f,c in zip(mesh.polygons,colors):
    for i in f.loop_indices:
        uv.data[i].uv = ((palette.index(c)+.5)/len(palette),.5)
mesh.calc_loop_triangles()
print('Triangles',len(mesh.loop_triangles),flush=True)
assert len(mesh.loop_triangles)<=3000
bpy.ops.export_scene.gltf(filepath=str(root/'shop3d/models/store/레일계산대.glb'),
                          export_format='GLB',export_yup=True,export_vertex_color='NONE')

scene.render.engine = 'CYCLES'
scene.cycles.samples = 16
scene.cycles.use_denoising = True
scene.render.resolution_x,scene.render.resolution_y = 800,600
scene.render.resolution_percentage = 100
scene.world = bpy.data.worlds.new('Studio')
scene.world.use_nodes = True
world = scene.world.node_tree
bg = world.nodes.get('Background')
bg.inputs[0].default_value = (.95,.88,.79,1)
mix = world.nodes.new('ShaderNodeMath')
mix.operation = 'MULTIPLY_ADD'
mix.inputs[1].default_value = 10
mix.inputs[2].default_value = .64
world.links.new(world.nodes.new('ShaderNodeLightPath').outputs[0],mix.inputs[0])
world.links.new(mix.outputs[0],bg.inputs[1])
scene.view_settings.view_transform = 'AgX'
scene.view_settings.look = 'AgX - Medium High Contrast'
for xyz,power in [((-4,-4,7),510),((4,3,6),420)]:
    bpy.ops.object.light_add(type='AREA',location=xyz)
    lamp = bpy.context.object
    lamp.data.energy = power
    lamp.data.shape = 'DISK'
    lamp.data.size = 5
    lamp.rotation_euler = (-lamp.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add()
cam = scene.camera = bpy.context.object
cam.data.type = 'ORTHO'
cam.data.ortho_scale = 6.25
for label,s in [('a',-1),('b',1)]:
    cam.location = (7*s,8*s,6.65)
    cam.rotation_euler = (Vector((0,0,1.03))-cam.location).to_track_quat('-Z','Y').to_euler()
    scene.render.filepath = str(root/f'.godot/belt_preview_{label}.png')
    bpy.ops.render.render(write_still=True)

