"""blender -b --factory-startup -t 4 -P tools/build_revolving.py
백화점 회전문: 가만히 있는 틀과 도는 날개 셋, 양옆의 여닫이문. 정문 벽이 트인 너비(3.44)에 맞춰 반은 안, 반은 밖에 선다 (대표님 2026-12-27).
build_dept_v2.py를 다시 돌리면 예전 통짜 문이 바닥층에 되살아나므로 그 뒤에 이것도 돌린다."""
import bpy as b, json, struct
from pathlib import Path
from math import pi,sin,cos,radians
here=Path(__file__).resolve()
# 색·재질·면 만드는 도구는 백화점 것을 그대로 쓴다
exec(compile((here.parent/'build_dept_v2.py').read_text(encoding='utf8').split('b.ops.import_scene')[0],str(here),'exec'))
TOP=3.92
def at(r,a,y):return (r*sin(a),y,r*cos(a))
def ring(k,r0,r1,y0,y1,a0,a1,n,tint=None):
    """각도 a0~a1의 둥근 띠. 다 돌면 끝면이 없다"""
    whole=a1-a0>2*pi-.01
    for i in range(n):
        p,q=(a0+(a1-a0)*(i+t)/n for t in (0,1))
        poly(k,[at(r1,p,y0),at(r1,q,y0),at(r1,q,y1),at(r1,p,y1)],tint)
        poly(k,[at(r1,p,y1),at(r1,q,y1),at(r0,q,y1),at(r0,p,y1)] if r0 else [at(r1,p,y1),at(r1,q,y1),(0,y1,0)],tint)
        if r0:poly(k,[at(r0,q,y0),at(r0,p,y0),at(r0,p,y1),at(r0,q,y1)],tint)
        if y0>.05:poly(k,[at(r0,p,y0),at(r0,q,y0),at(r1,q,y0),at(r1,p,y0)] if r0 else [at(r1,q,y0),at(r1,p,y0),(0,y0,0)],tint)
    if not whole:
        poly(k,[at(r1,a0,y0),at(r1,a0,y1),at(r0,a0,y1),at(r0,a0,y0)],tint)
        poly(k,[at(r1,a1,y1),at(r1,a1,y0),at(r0,a1,y0),at(r0,a1,y1)],tint)
def beam(k,a,r0,r1,y0,y1,w,tint=None):
    """가운데에서 각도 a로 뻗은 네모 막대"""
    def p(r,s,y):return (r*sin(a)+s*cos(a),y,r*cos(a)-s*sin(a))
    v=[p(r,s,y) for r in (r0,r1) for y in (y0,y1) for s in (-w/2,w/2)]
    for ids in ((4,5,7,6),(1,0,2,3),(0,4,6,2),(5,1,3,7),(2,6,7,3),(0,1,5,4)):poly(k,[v[i] for i in ids],tint)
def sheet_of(points,tint):poly(V,points,tint)

def still():
    start('회전문틀')
    ring(T,0,1.60,0,.035,0,2*pi,40)                       # 어두운 발판
    ring(G,1.60,1.74,0,.05,0,2*pi,40)
    for s in (0,pi):                                       # 좌우 둥근 유리벽
        a0,a1=s+radians(46),s+radians(134)
        for i in range(12):
            p,q=(a0+(a1-a0)*(i+t)/12 for t in (0,1))
            sheet_of([at(1.67,p,.1),at(1.67,q,.1),at(1.67,q,TOP),at(1.67,p,TOP)],'a4dfdd')
        ring(G,1.61,1.73,.05,.36,a0,a1,12)
        ring(G,1.63,1.71,1.22,1.32,a0,a1,12)
        for a in (a0,(a0+a1)/2,a1):beam(G,a,1.60,1.74,.05,TOP,.12)
    ring(G,0,1.76,TOP,TOP+.10,0,2*pi,40)                  # 지붕
    ring(T,0,1.70,TOP+.10,TOP+.30,0,2*pi,40)
    ring(G,0,1.76,TOP+.30,TOP+.42,0,2*pi,40)
def turning():
    start('회전문날개')
    ring(G,0,.11,.05,TOP,0,2*pi,12)
    ring(G,0,.19,.05,.16,0,2*pi,16)
    ring(G,0,.19,TOP-.14,TOP,0,2*pi,16)
    for i in range(3):
        a=i*2*pi/3
        beam(G,a,1.44,1.55,.09,TOP-.06,.10)
        for y,h in ((.09,.46),(TOP-.2,TOP-.06)):beam(G,a,.1,1.45,y,h,.085)
        def p(r,y):return (r*sin(a),y,r*cos(a))
        sheet_of([p(.1,.46),p(1.45,.46),p(1.45,TOP-.2),p(.1,TOP-.2)],'80c3d7')
        for s in (-1,1):                                    # 미는 손잡이
            c,d=cos(a)*s*.13,-sin(a)*s*.13
            def bar(r0,r1,y0,y1,near,far):
                v=[(r*sin(a)+cos(a)*s*t,y,r*cos(a)-sin(a)*s*t) for r in (r0,r1) for y in (y0,y1) for t in ((near,far) if s>0 else (far,near))]
                for ids in ((4,5,7,6),(1,0,2,3),(0,4,6,2),(5,1,3,7),(2,6,7,3),(0,1,5,4)):poly(G,[v[j] for j in ids])
            bar(.32,1.3,1.22,1.32,.10,.18)
            for r in (.42,1.12):bar(r,r+.08,1.23,1.31,.0,.12)
def block_of(k,x0,x1,y0,y1,z0,z1,tint=None):
    v=[(x,y,z) for z in (z0,z1) for y in (y0,y1) for x in (x0,x1)]
    for ids in ((4,5,7,6),(1,0,2,3),(0,4,6,2),(5,1,3,7),(2,6,7,3),(0,1,5,4)):poly(k,[v[i] for i in ids],tint)
DOOR=3.62
def beside():
    """옆문을 둘러싼 틀과 문 위 유리. 앞벽이 내려가면 같이 숨는다"""
    start('회전문옆틀')
    for s in (-1,1):
        a,c=sorted((s*1.74,s*4.4))
        for x in ((1.80),(4.34)):block_of(G,s*x-.06,s*x+.06,0,4.81,-.03,.22)
        block_of(G,a,c,DOOR+.02,DOOR+.20,-.03,.22)
        block_of(G,a,c,4.67,4.81,-.03,.22)
        block_of(G,s*3.07-.05,s*3.07+.05,DOOR+.2,4.67,.03,.16)
        sheet_of([(a,DOOR+.2,.09),(c,DOOR+.2,.09),(c,4.67,.09),(a,4.67,.09)],'a4dfdd')
        block_of(T,a+.06,c-.06,0,.02,-.03,.22)
def leaf():
    """옆문 한 짝: 경첩이 원점, 오른쪽으로 1.2"""
    start('회전문옆문')
    w=1.20
    for x0,x1 in ((0,.10),(w-.10,w)):block_of(G,x0,x1,.04,DOOR,-.045,.045)
    for y0,y1 in ((.04,.40),(DOOR-.14,DOOR)):block_of(G,.10,w-.10,y0,y1,-.04,.04)
    sheet_of([(.1,.4,0),(w-.1,.4,0),(w-.1,DOOR-.14,0),(.1,DOOR-.14,0)],'80c3d7')
    for z in (-.13,.13):
        block_of(G,w-.26,w-.19,.95,2.15,z-.035,z+.035)
        for y in (1.05,2.0):block_of(G,w-.25,w-.20,y,y+.06,min(0,z),max(0,z))
for name,make in (('틀',still),('날개',turning),('옆틀',beside),('옆문',leaf)):
    make()
    finish(empty("축"))
    o=b.data.objects[label]
    b.ops.object.select_all(action='DESELECT');o.select_set(True)
    b.ops.export_scene.gltf(filepath=str(out/('회전문_%s.glb'%name)),use_selection=True,export_vertex_color='NONE',export_texcoords=True,export_all_vertex_colors=False,export_materials='EXPORT',export_image_format='AUTO')
    print('면',name,sum(len(f.vertices)-2 for f in o.data.polygons),flush=True)

def strip(path,name):
    """glb에서 노드 하나를 빼고 쓰던 자료까지 지운다"""
    data=path.read_bytes();n=struct.unpack_from('<I',data,12)[0]
    doc=json.loads(data[20:20+n]);blob=data[28+n:]
    gone=[i for i,o in enumerate(doc['nodes']) if o.get('name')==name]
    if not gone:return
    # 옆문이 들어갈 붙박이 유리도 도려낸다: 가운데에서 1.7~4.4, 땅에서 4.81까지
    wall=next(o for o in doc['nodes'] if o.get('name')=='앞오른벽')
    for q in doc['meshes'][wall['mesh']]['primitives']:
        def view(i):
            a=doc['accessors'][i];return a,doc['bufferViews'][a['bufferView']].get('byteOffset',0)+a.get('byteOffset',0)
        a,at_=view(q['attributes']['POSITION']);v=[struct.unpack_from('<3f',blob,at_+12*i) for i in range(a['count'])]
        a,at_=view(q['indices']);f={5123:'H',5125:'I'}[a['componentType']]
        ids=struct.unpack_from('<%d%s'%(a['count'],f),blob,at_)
        def cut(t):return all(1.71<abs(v[i][0]-C)<4.41 and -.01<v[i][1]<4.82 and F-.01<v[i][2]<F+.42 for i in t)
        left=[i for n in range(0,len(ids),3) if not cut(ids[n:n+3]) for i in ids[n:n+3]]
        print('도려냄',(len(ids)-len(left))//3)
        blob=blob[:at_]+struct.pack('<%d%s'%(len(left),f),*left)+blob[at_+struct.calcsize('<%d%s'%(len(left),f)):]
        a['count']=len(left);doc['bufferViews'][a['bufferView']]['byteLength']=struct.calcsize('<%d%s'%(len(left),f))
    keep=[i for i in range(len(doc['nodes'])) if i not in gone];new={o:i for i,o in enumerate(keep)}
    doc['nodes']=[doc['nodes'][i] for i in keep]
    for o in doc['nodes']+doc['scenes']:
        k='children' if 'children' in o else 'nodes'
        if k in o:o[k]=[new[i] for i in o[k] if i in new]
    def pick(key,used):
        m={o:i for i,o in enumerate(sorted(used))};doc[key]=[doc[key][i] for i in sorted(used)];return m
    m=pick('meshes',{o['mesh'] for o in doc['nodes'] if 'mesh' in o})
    for o in doc['nodes']:
        if 'mesh' in o:o['mesh']=m[o['mesh']]
    parts=[p for mesh in doc['meshes'] for p in mesh['primitives']]
    m=pick('accessors',{i for p in parts for i in [p['indices'],*p['attributes'].values()]})
    for p in parts:
        p['indices']=m[p['indices']];p['attributes']={k:m[i] for k,i in p['attributes'].items()}
    users=[*doc['accessors'],*[i for i in doc.get('images',[]) if 'bufferView' in i]]
    m=pick('bufferViews',{u['bufferView'] for u in users})
    for u in users:u['bufferView']=m[u['bufferView']]
    body=b''
    for v in doc['bufferViews']:
        piece=blob[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']]
        v['byteOffset']=len(body);body+=piece+b'\0'*(-len(piece)%4)
    doc['buffers'][0]['byteLength']=len(body)
    text=json.dumps(doc,ensure_ascii=False,separators=(',',':')).encode();text+=b' '*(-len(text)%4)
    path.write_bytes(struct.pack('<4sII',b'glTF',2,28+len(text)+len(body))+struct.pack('<I4s',len(text),b'JSON')+text+struct.pack('<I4s',len(body),b'BIN\0')+body)
strip(out/'백화점_바닥층.glb','회전문')
