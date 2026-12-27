extends "res://tools/dept_walkers.gd"
# 확인용: 집 안을 돌아다니는 주인공과 손님. 길 지도는 tools/home_walk.json (node tools/home_walk_map.js)
const COUNT := [1,1,1,1,1,1,1]   # 집에는 주인공 혼자 (대표님 2026-12-23)
var spots: Array[Vector2] = []
func begin(shop, dept, number := 0, count := 0):
	rng.seed = 11+number
	map = JSON.parse_string(FileAccess.get_file_as_string("res://tools/home_walk.json")).floors[number]
	dist = Marshalls.base64_to_raw(map.dist)
	grid.region = Rect2i(0,0,int(map.w),int(map.h))
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for y in int(map.h): for x in int(map.w):
		var d := dist[y*int(map.w)+x]
		if d < 8: grid.set_point_solid(Vector2i(x,y))
		else:
			if d < 14: grid.set_point_weight_scale(Vector2i(x,y),1.0+(14-d)*0.12)
			if d < 12: spots.append(spot(Vector2i(x,y)))   # 가구나 벽 바로 앞
	for i in count if count > 0 else COUNT[number]:
		var at := aisle()
		for k in 60:
			if people.all(func(p): return p.at.distance_to(at) > 2.2): break
			at = aisle()
		var actor: Node3D = null
		if dept:
			actor = dept.put(shop,KINDS[i%KINDS.size()],Vector3(at.x,0.02,at.y),rng.randf()*360)
			actor.reparent(self)
			Walk.new().bind(actor,preload("res://shop3d/guest_variants.gd").model_id(KINDS[i%KINDS.size()]))
		people.append({"at":at,"v":Vector2.ZERO,"path":PackedVector2Array(),"wait":rng.randf()*2.0,"plan":[],"goal":at,"look":Vector2.ZERO,"still":0.0,"node":actor,"base":actor.position.y if actor else 0.0,"job":"","through":0.0,"shop":-1})
func aisle() -> Vector2:
	for k in 400:
		var p := Vector2(rng.randf_range(map.x0,-map.x0),rng.randf_range(map.z0,-map.z0))
		if room(p) > 0.95: return p
	return Vector2.ZERO
func next(p: Dictionary):
	# 가구 앞에 가서 잠깐 보고, 다음 자리로
	var to := aisle()
	p.look = Vector2.ZERO
	if rng.randf() < 0.7:
		to = spots[rng.randi()%spots.size()]
		p.look = Vector2(room(to-Vector2(0.4,0))-room(to+Vector2(0.4,0)),room(to-Vector2(0,0.4))-room(to+Vector2(0,0.4))).normalized()
	if taken(to,p):
		p.wait = 0.3
		return
	p.goal = to
	p.job = "look"
	stats.browse["곳"] = stats.browse.get("곳",0)+1
	route(p)
