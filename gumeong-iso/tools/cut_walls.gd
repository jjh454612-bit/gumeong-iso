extends SceneTree
## 층 안을 볼 때 쓰는 벽: 외벽 모델에서 왼쪽 벽과 뒤쪽 벽만 바닥 끝선에 맞춰 평평하게 자르고 단면을 메운다 (대표님 2026-12-22)
## 외벽 모델(glb)을 바꾸면 다시 실행: --headless --script res://tools/cut_walls.gd
const EPS := 0.002   # 끝선에 딱 놓인 앞벽 면이 단면에 걸리지 않게
const JOBS := [["대형마트","2층/외벽_001","2층/실내바닥_001"]]
var fails := 0

func _initialize():
	for j in JOBS:
		var n: Node = load("res://shop3d/models/store/%s.glb"%j[0]).instantiate()
		var wall: MeshInstance3D = n.get_node(j[1])
		var b: AABB = n.get_node(j[2]).get_aabb()
		var left := b.position.x+0.62      # 왼쪽 벽 안쪽 창턱까지
		var back := b.position.z+0.63
		var front := b.end.z-EPS
		var right := b.end.x-EPS
		var out := ArrayMesh.new()
		var from := []
		for s in wall.mesh.get_surface_count():
			var gap := s*0.005   # 띠와 벽의 단면이 같은 자리에서 깜빡이지 않게 재질마다 조금씩 안쪽에서 자른다
			var tris := read(wall.mesh.surface_get_arrays(s))
			# 왼쪽 벽: 앞 끝선에서 자르고 메움. 뒤쪽 벽: 오른쪽 끝선에서 자르고 메움
			var all := []
			var open := 0
			for part in pieces(tris):   # 맞닿은 부품끼리 단면이 엉키지 않게 하나씩
				var a := clip(clip(part,Plane(Vector3.RIGHT,left),true),Plane(Vector3.BACK,front-gap),true)
				var c := clip(clip(clip(part,Plane(Vector3.LEFT,-left),true),Plane(Vector3.BACK,back),true),Plane(Vector3.RIGHT,right-gap),true)
				open += holes(a)+holes(c)
				all.append_array(a)
				all.append_array(c)
			if all.is_empty(): continue
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,write(all))
			from.append(s)
			if open: print("  뚫린 변 ",open," 면 ",s); fails += 1
		out.set_meta("source",from)
		var box := out.get_aabb()
		if box.end.x > right+0.001 or box.end.z > front+0.001: fails += 1
		var err := ResourceSaver.save(out,"res://shop3d/models/store/%s_실내벽.res"%j[0],ResourceSaver.FLAG_COMPRESS)
		print(j[0]," 저장 ",err," 범위 ",box.position," ~ ",box.end," 바닥 끝 ",b.end)
		n.free()
	print("벽 자르기 통과" if fails==0 else "실패 %d"%fails)
	quit(fails)

func read(a: Array) -> Array:
	var out := []
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for t in range(0,idx.size(),3):
		var tri := []
		for k in 3: tri.append([a[Mesh.ARRAY_VERTEX][idx[t+k]],a[Mesh.ARRAY_NORMAL][idx[t+k]]])
		out.append(tri)
	return out

func write(tris: Array) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tri in tris:
		for v in tri: st.set_normal(v[1]); st.add_vertex(v[0])
	st.index()
	return st.commit_to_arrays()

func less(a: Vector3, b: Vector3) -> bool:
	if a.x != b.x: return a.x < b.x
	return a.y < b.y if a.y != b.y else a.z < b.z

## 두 꼭짓점 사이 단면 위의 점 (이웃 삼각형과 똑같은 값이 나오게 늘 같은 순서로)
func meet(p: Array, q: Array, plane: Plane) -> Array:
	if less(q[0],p[0]): var w := p; p = q; q = w
	var d := plane.distance_to(p[0]); var t := d/(d-plane.distance_to(q[0]))
	return [p[0].lerp(q[0],t),p[1].lerp(q[1],t).normalized()]

## plane 바깥(법선 쪽)을 버린다. cap이면 잘린 단면을 메운다
func clip(tris: Array, plane: Plane, cap: bool) -> Array:
	var out := []
	var edges := []
	for tri in tris:
		var poly := []
		var cut := []
		for k in 3:
			var p: Array = tri[k]; var q: Array = tri[(k+1)%3]
			var pin := plane.distance_to(p[0]) <= 0.0; var qin := plane.distance_to(q[0]) <= 0.0
			if pin: poly.append(p)
			if pin != qin:
				var m := meet(p,q,plane); poly.append(m); cut.append([m[0],pin])
		if poly.size() < 3: continue
		for k in range(1,poly.size()-1): out.append([poly[0],poly[k],poly[k+1]])
		# 나가는 점 → 들어오는 점 방향의 단면 변
		if cut.size()==2: edges.append([cut[0][0],cut[1][0]] if cut[0][1] else [cut[1][0],cut[0][0]])
	if cap: out.append_array(fill(edges,plane))
	return out

func key(p: Vector3) -> Vector3i: return Vector3i((p*2000.0).round())

func fill(edges: Array, plane: Plane) -> Array:
	var next := {}
	for e in edges:
		if key(e[0])==key(e[1]): continue
		if not next.has(key(e[0])): next[key(e[0])] = []
		next[key(e[0])].append(e)
	var out := []
	while not next.is_empty():
		var start: Vector3i = next.keys()[0]; var at := start; var path := []
		while next.has(at):
			var e: Array = next[at].pop_back()
			if next[at].is_empty(): next.erase(at)
			path.append(e[0]); at = key(e[1])
			# 지나온 점에 다시 닿으면 거기까지가 고리 하나
			for k in path.size():
				if key(path[k])!=at: continue
				out.append_array(face(path.slice(k),plane))
				path = path.slice(0,k)
				break
			if path.is_empty(): break
		if not path.is_empty(): print("  안 닫힌 단면 ",path.size()); fails += 1
	return out

func face(loop: Array, plane: Plane) -> Array:
		var out := []
		var u := Vector3.UP; var v := plane.normal.cross(u)
		var flat := PackedVector2Array()
		for p in loop: flat.append(Vector2(p.dot(u),p.dot(v)))
		var ids := Geometry2D.triangulate_polygon(flat)
		if ids.is_empty() and loop.size()>2: print("  메우지 못한 단면 ",loop); fails += 1
		for t in range(0,ids.size(),3):
			var a: Vector3 = loop[ids[t]]; var b: Vector3 = loop[ids[t+1]]; var c: Vector3 = loop[ids[t+2]]
			if (c-a).cross(b-a).dot(plane.normal) < 0: var w := b; b = c; c = w   # 앞면은 시계 방향
			out.append([[a,plane.normal],[b,plane.normal],[c,plane.normal]])
		return out

## 이어진 덩어리끼리 나눈다
func pieces(tris: Array) -> Array:
	var par := {}
	var root := func(x):
		while par[x]!=x: par[x]=par[par[x]]; x=par[x]
		return x
	for tri in tris:
		for v in tri:
			if not par.has(key(v[0])): par[key(v[0])]=key(v[0])
		par[root.call(key(tri[0][0]))]=root.call(key(tri[1][0]))
		par[root.call(key(tri[1][0]))]=root.call(key(tri[2][0]))
	var groups := {}
	for tri in tris:
		var r = root.call(key(tri[0][0]))
		if not groups.has(r): groups[r]=[]
		groups[r].append(tri)
	return groups.values()

## 메운 뒤에도 뚫린 변
func holes(tris: Array) -> int:
	var seen := {}
	var where := {}
	for tri in tris:
		for k in 3:
			var a := key(tri[k][0]); var b := key(tri[(k+1)%3][0])
			if a==b: continue
			var flip := str(a) > str(b)
			var id := [b,a] if flip else [a,b]
			seen[id] = seen.get(id,0)+(-1 if flip else 1); where[id] = [tri[k][0],tri[(k+1)%3][0]]
	var n := 0
	for id in seen:
		if seen[id]==0: continue
		var p: Vector3 = where[id][0]; var q: Vector3 = where[id][1]
		if n<4: print("    ",p,q)
		n += 1
	return n
