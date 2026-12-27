extends SceneTree
# 확인용: 13×18칸 백화점 한 층에 매장 열 곳을 섞어 놓는다. tools/run_dept.ps1 로 띄운다 (저장은 건드리지 않는다)
# 배치도: 왼쪽 0~3칸, 오른쪽 9~12칸이 매장, 가운데 큰길 5칸. 세로는 매장 셋, 가로 길 3칸, 매장 둘. 왼쪽 벽 가로 길 끝이 엘리베이터.
const C := 21.6/7.0
const ROWS := [1.5,4.5,7.5,13.5,16.5]
# 모델, 이름, 글자색, 직원, 최고급인지
# 층마다 [왼쪽 다섯 자리, 오른쪽 다섯 자리]. 빈자리는 []
const FLOORS := [
	[[["espre","에스프레메스","6b3a24","deer",true],["pandada","판다다","2b2a2e","bear",false],["pureot","푸렀다","5f93c4","rabbit",false],["gossi","고씨","1f5a42","gcat",false],["kkochi","꼬치","d8635c","pig",false]],
	[["carbo","까르보띠에","8a5a24","giraffe",true],["chanal","채날","2b2a2e","sheep",false],["roibeu","로이브땅","6b3f26","dog",false],["goyangid","고양이드","ffe3a0","wcat",true],["bolgaji","볼가지","1d5560","squirrel",false]]],
	[[["daom","다옴","24355f","hen",true],["echwi","에취드","3f9d7f","chick",false],["stload","ST로딩","343a78","cat",false],["swaro","스와로보드","4a6f8f","duck",false],["olive","올리브늙","5a3a22","turtle",false]],
	[["lips","입술로랑","ffe3c8","pig",true],["seolle","설레수","c04a70","hamster",false],["tiara","티아라와 귀","3f2466","elephant",false],["clover","세잎클로버","1f5a41","rabbit",true],["samsibi","32","c2456f","gcat",true]]],
	[[["gwang","광역시","3a3b41","gcat",true],["uniq","유니크","b9675a","rabbit",false],["tom","톰브라우니","4a2a20","bear",false],["geobuk","거북이","5d7d4f","turtle",false],["dal","달다방","26315f","hen",true]],
	[["mung","뭉글레앙","3f78a3","sheep",true],["apollo","아폴로","2f4672","penguin",false],["red","레드바틀","b3242b","wcat",true],["balle","발레이시아","b0505a","duck",true],["stick","막대기셋","2f6247","bear",true]]],
	[[["naki","나의 키","ffe3a8","gcat",true],["canvas","캔버스","8a5a3a","cat",false],["heonbal","헌발란스","55575f","elephant",false],["eodiya","어디야","2f4b7c","turtle",false],["mini","미니커피","b06a14","chick",false]],
	[["samseon","삼선","ffe3a8","penguin",true],["pyobeom","표범","4a5a2f","rabbit",false],["dugae","두개다방","b02e35","sheep",false],["appda","앞다방","6b4029","pig",false],["ppans","빤스","6b4a30","hamster",false]]],
	[[["sasung","사성","3d7fb0","penguin",true],["saomi","45美","d9601f","chick",false],["elgo","엘고양이","7d2b48","gcat",false],["daitson","다있손","ffffff","elephant",false],["son","손","fff0d0","dog",false]],
	[["mango","망고","d9702a","giraffe",true],["burger","햄버거집","b5452f","hamster",false],["baguette","서울바게뜨","4c5561","turtle",false],["hagin","하긴다조아","6a1a2b","rabbit",true],["toystore","장난감","c0453c","hamster",false]]],
]
# 큰 매장 층: 서점은 가로 길 위쪽 전부, 키즈카페는 아래쪽 전부. 모델, 이름, 글자색, 직원, 가운데 세로 칸
const BIG := [["bookstore","서점","2f5f46","squirrel",4.5],["kidscafe","키즈카페","b8586a","bear",15.0]]
const BIG_GUESTS := [["cat",-3.4,-6,0],["duck",4.2,-14.4,-90],["elephant",-6,2.6,-90],["lion",6,4.4,90],["otter",-2.6,18.6,-150],["chick",3,3.2,60],["fennec",10.6,-6.0,200],["hen",-9,-17.5,20]]
# 영화관 층: 로비 모델이 층 전체 좌표를 쓰고, 상영관 둘은 왼쪽 위 6×9칸
const CINEMA_GUESTS := [["cat",2.4,-9,150],["bear",11.3,-16.4,180],["chick",17.2,-14.6,180],["rabbit",-15.6,14.6,-90],["penguin",-14,5,60],["fennec",0.2,20.5,-60],["lion",9.8,17.2,120],["elephant",3.4,7.5,170],["horse",-14.6,23.6,-90]]
var world: Node3D
var glow := GradientTexture2D.new()
func _initialize(): run.call_deferred()
func box_of(node: Node3D) -> AABB:
	var out := AABB()
	for m in node.find_children("*","MeshInstance3D",true,false):
		var b: AABB = m.global_transform*m.get_aabb()
		out = b if out.size == Vector3.ZERO else out.merge(b)
	return out
func put(shop, id: String, at: Vector3, turn: float) -> Node3D:
	var a = shop.model(id,world)
	a.scale = Vector3.ONE*preload("res://shop3d/guest_variants.gd").size_for(id)
	a.rotation.y = deg_to_rad(turn)
	a.position = at
	a.position.y += at.y-box_of(a).position.y
	return a
func shine(parent: Node3D, at: Vector3, size: Vector2, tint: Color):
	# 불빛 번짐: 진짜 전등 대신 가벼운 그림 한 장
	var quad := QuadMesh.new()
	quad.size = size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = glow
	mat.albedo_color = tint
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	quad.material = mat
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
func title(sign_at: Node3D, text: String, ink: Color, wide: float, tall: float, lit: bool, mirrored: bool):
	var letters := TextMesh.new()
	letters.text = text
	letters.font = load("res://fonts/Jua-Regular.ttf")
	letters.font_size = 48
	letters.depth = 0.02
	letters.pixel_size = 0.01
	var size: Vector3 = letters.get_aabb().size
	letters.pixel_size *= minf(wide/size.x,tall/size.y)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = ink
	if lit:
		mat.emission_enabled = true
		mat.emission = ink
		mat.emission_energy_multiplier = 0.9
	letters.material = mat
	var holder := Node3D.new()
	if mirrored: holder.scale.x = -1
	sign_at.add_child(holder)
	var node := MeshInstance3D.new()
	node.mesh = letters
	holder.add_child(node)
	node.position = -letters.get_aabb().get_center()+Vector3(0,0,0.012)
func glass(at: Vector3):
	var a: Node3D = load("res://shop3d/models/shops/dept_glass.glb").instantiate()
	world.add_child(a)
	a.position = at
	var pane := QuadMesh.new()
	pane.size = Vector2(8.8+C,4.3)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shop3d/shop_glass.gdshader")
	pane.material = mat
	var node := MeshInstance3D.new()
	node.mesh = pane
	node.position.y = 2.39
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	a.add_child(node)
func place(shop, info: Array, at: Vector3, mirrored: bool, view, wide := 1.38, tall := 0.42):
	if info.is_empty(): return
	var path := "res://shop3d/models/shops/%s.glb" % info[0]
	if not ResourceLoader.exists(path): return
	var a: Node3D = load(path).instantiate()
	world.add_child(a)
	a.position = at
	if mirrored: a.scale.x = -1
	var side := -1.0 if mirrored else 1.0
	var spot: Node3D = a.find_child("Staff",true,false)
	var look := Vector3(side,0,0)
	var stand := at+Vector3(-3.75*side,0.05,-0.15)
	if spot:
		look = spot.global_basis.x
		stand = spot.global_position+Vector3(0,0.05,0)
	put(shop,info[3],stand,rad_to_deg(atan2(look.x,look.z)))
	var board: Node3D = a.find_child("SignBoard",true,false)
	var star: Node3D = a.find_child("Hero",true,false)
	if mirrored and star: star.scale.x = -1
	if mirrored and board:   # 세우는 간판은 다시 화면 쪽을 보게
		board.scale.x = -1
	var sign_at: Node3D = a.find_child("Sign",true,false)
	title(sign_at,info[1],Color(info[2]),1.5 if info[4] else wide,0.44 if info[4] else tall,info[4] and Color(info[2]).get_luminance() > 0.5,mirrored and board == null)
	var behind: Node3D = a.find_child("SignBack",true,false)
	if behind: title(behind,info[1],Color(info[2]),wide,tall,false,false)
	var wall: Node3D = a.find_child("Wall",true,false)
	if wall:
		shine(wall,Vector3(-2.35,3.35,-4.17),Vector2(5.6,3.9),Color(1,0.8,0.48,0.62))
		for lamp in a.find_children("Lamp*","Node3D",true,false): shine(wall,lamp.position+Vector3(0,0,0.1),Vector2(2.3,3.6),Color(1,0.84,0.56,0.6))
		view.back.append(wall)
		view.back.append(sign_at)
func run():
	var args := OS.get_cmdline_user_args()
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5,0.5)
	glow.fill_to = Vector2(1.0,0.5)
	glow.gradient = Gradient.new()
	glow.gradient.offsets = PackedFloat32Array([0,0.45,1])
	glow.gradient.colors = PackedColorArray([Color(1,1,1,0.75),Color(1,1,1,0.28),Color(1,1,1,0)])
	# 게임과 똑같은 빛을 쓰려고 가게를 잠깐 띄워 해와 하늘을 가져온다
	var shop = load("res://shop3d/shop.tscn").instantiate()
	var tag := str(int(Time.get_unix_time_from_system()))
	shop.sim.layout_path = "res://.godot/dept_%s_layout.cfg" % tag
	shop.sim.decor_path = "res://.godot/dept_%s_decor.cfg" % tag
	root.add_child(shop)
	shop.sim.weather = "sun"
	await create_timer(1.0).timeout
	world = Node3D.new()
	world.set_script(load("res://tools/dept_view.gd"))
	for name in ["Sun","Environment"]:
		var copy = shop.get_node(name).duplicate()
		if name == "Environment": copy.environment = shop.get_node(name).environment.duplicate()
		else: copy.directional_shadow_max_distance = 260.0
		if name == "Sun":   # 실내: 햇빛 대신 천장에서 고르게 떨어지는 따뜻한 빛, 짧고 옅은 그림자
			copy.rotation_degrees = Vector3(-77,20,0)
			copy.light_color = Color(1,0.93,0.82)
			copy.light_energy *= 0.5
			copy.shadow_opacity = 0.5
			copy.shadow_blur = 2.5
		else:
			copy.environment.background_color = Color("4a3d38")
			copy.environment.ambient_light_color = Color(1,0.94,0.86)
		world.add_child(copy)
	for i in args.size():
		if args[i] == "yaw": world.yaw = float(args[i+1])
		if args[i] == "zoom": world.zoom = float(args[i+1])
		if args[i] == "at": world.pan = Vector3(float(args[i+1]),0,float(args[i+2]))
	root.add_child(world)
	root.msaa_3d = Viewport.MSAA_4X
	var view = world
	for number in FLOORS.size():
		world = Node3D.new()
		view.add_child(world)
		view.floors.append(world)
		build(shop,number,view)
	world = Node3D.new()
	view.add_child(world)
	view.floors.append(world)
	build_big(shop,view)
	world = Node3D.new()
	view.add_child(world)
	view.floors.append(world)
	build_cinema(shop,view)
	world = view
	for i in args.size():
		if args[i] == "floor": world.show_floor(int(args[i+1])-1)
	if not "floor" in args: world.show_floor(0)
	if not ("shot" in args or "film" in args) or "buttons" in args: world.buttons()
	shop.queue_free()
	world.cam.make_current()
	world.place()
	if "film" in args:   # 영상: 층마다 전체를 보여 주고, 뒤쪽 매장에 가까이 간다 (--write-movie 와 함께)
		for n in FLOORS.size():
			world.show_floor(n)
			for w in world.floors[n].find_children("*","Node3D",true,false):
				if w.has_method("ahead"): w.ahead(14.0)
			for view_at in [[50.0,Vector3(0,0,-1),6.0],[25.0,Vector3(-9,0,-13) if n%2 == 0 else Vector3(11,0,-12),5.0]]:
				world.zoom = view_at[0]
				world.pan = view_at[1]
				world.place()
				await create_timer(view_at[2]).timeout
		quit()
		return
	if "shot" in args:
		await create_timer(1.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/dept_%s.png" % args[args.find("shot")+1])
		quit()
func build_cinema(shop, view):
	var hall: Node3D = load("res://shop3d/models/shops/dept_hall.glb").instantiate()
	world.add_child(hall)
	view.back.append(hall.get_node("Back"))
	view.left.append(hall.get_node("Left"))
	place(shop,["cinema_lobby","영화관","a83a44","hamster",false],Vector3(0,0.02,0),false,view,2.0,0.54)
	if ResourceLoader.exists("res://shop3d/models/shops/cinema_rooms.glb"):
		var rooms: Node3D = load("res://shop3d/models/shops/cinema_rooms.glb").instantiate()
		world.add_child(rooms)
		rooms.position = Vector3(-10.8,0.02,-13.8)
		if rooms.has_node("Wall"): view.back.append(rooms.get_node("Wall"))
		if rooms.has_node("WallLeft"): view.left.append(rooms.get_node("WallLeft"))
	var lift: Node3D = load("res://shop3d/models/shops/dept_lift.glb").instantiate()
	world.add_child(lift)
	lift.position = Vector3(-6.5*C,0,1.5*C)
	lift.rotation.y = PI/2
	view.left.append(lift)
	for g in CINEMA_GUESTS: put(shop,g[0],Vector3(g[1],0.09,g[2]),g[3])
func build_big(shop, view):
	var hall: Node3D = load("res://shop3d/models/shops/dept_hall.glb").instantiate()
	world.add_child(hall)
	view.back.append(hall.get_node("Back"))
	view.left.append(hall.get_node("Left"))
	for info in BIG: place(shop,[info[0],info[1],info[2],info[3],false],Vector3(0,0.02,(info[4]-9.0)*C),false,view,1.9,0.54)
	var lift: Node3D = load("res://shop3d/models/shops/dept_lift.glb").instantiate()
	world.add_child(lift)
	lift.position = Vector3(-6.5*C,0,1.5*C)
	lift.rotation.y = PI/2
	view.left.append(lift)
	for g in BIG_GUESTS: put(shop,g[0],Vector3(g[1],0.09,g[2]),g[3])
func build(shop, number: int, view):
	var plan: Array = FLOORS[number]
	var hall: Node3D = load("res://shop3d/models/shops/dept_hall.glb").instantiate()
	world.add_child(hall)
	view.back.append(hall.get_node("Back"))
	view.left.append(hall.get_node("Left"))
	for k in 5:
		var z: float = (ROWS[k]-9.0)*C
		place(shop,plan[0][k],Vector3(-5.0*C,0.02,z),false,view)
		place(shop,plan[1][k],Vector3(5.0*C,0.02,z),true,view)
	# 매장과 매장 사이 유리벽 (가로 길 쪽과 큰길 쪽은 트여 있다)
	# 가로 길(엘리베이터) 쪽도 막는다
	for row in [3,6,9,12,15]:
		for side in [-5.0,5.0]:
			var line: Array = plan[0 if side < 0 else 1]
			var next: int = {3:1,6:2,12:3,15:4}.get(row,-1)
			if next >= 0 and not line[next].is_empty() and line[next][4]: continue   # 최고급은 제 뒷벽이 유리벽을 대신한다
			glass(Vector3(side*C-signf(side)*C/2,0.02,(row-9.0)*C))
	var props := {"dept_fountain":[[Vector3(0,0.02,-4.5*C),0]],
		"dept_bench":[[Vector3(0,0.02,-7.4*C),180],[Vector3(0,0.02,-1.6*C),0],[Vector3(-1.1*C,0.02,6*C),90],[Vector3(1.1*C,0.02,6*C),-90]],
		"dept_lift":[[Vector3(-6.5*C,0,1.5*C),90]]}
	for id in props:
		if not ResourceLoader.exists("res://shop3d/models/shops/%s.glb" % id): continue
		for spot in props[id]:
			var a: Node3D = load("res://shop3d/models/shops/%s.glb" % id).instantiate()
			world.add_child(a)
			a.position = spot[0]
			a.rotation.y = deg_to_rad(spot[1])
			if id == "dept_lift": view.left.append(a)
	# 손님이 실제로 걸어 다닌다
	var walkers = load("res://tools/dept_walkers.gd").new()
	world.add_child(walkers)
	walkers.begin(shop,self,number)
