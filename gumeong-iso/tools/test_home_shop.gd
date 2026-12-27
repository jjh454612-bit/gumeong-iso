extends SceneTree

const Goods = preload("res://shop3d/home/goods.gd")
const Shop = preload("res://shop3d/home/shop.gd")
const MODELS := "res://shop3d/models/homes/"

var store := Shop.new()
var events := []

func _initialize() -> void:
	run.call_deferred()

func _check_goods() -> void:
	for id in Goods.GOODS:
		var g: Dictionary = Goods.GOODS[id]
		assert(ResourceLoader.exists(Goods.file(id)), id)
		assert(g.size.x > 0 and g.size.y > 0 and g.size.z > 0, id)
		assert((g.price > 0) != g.get("gift",false) and Goods.sale(id) == floori(g.price * 0.5), id)
		assert(g.tab >= 0 and g.tab < Goods.TABS.size(), id)
	for file in DirAccess.get_files_at(MODELS):
		if file.ends_with(".glb") and not file.begins_with("house_") and file != "lift.glb":
			assert(Goods.GOODS.has(file.get_basename()), file)
	for home in load("res://shop3d/home/homes.json").data:
		for item in home.items:
			if item[0] == "lift": continue
			assert(Goods.GOODS.has(item[0]), item[0])
			assert(is_equal_approx(Goods.GOODS[item[0]].lift, item[4] if item.size() > 4 else 0.0))

func _button(title: String) -> Button:
	for b: Button in store.find_children("*", "Button", true, false):
		if b.accessibility_name == title: return b
	return null

func _cards() -> Array:
	return store.find_children("*", "Button", true, false).filter(
		func(b): return Goods.GOODS.has(String(b.name)))

func run() -> void:
	_check_goods()
	var scene = load("res://shop3d/shop.tscn").instantiate()
	var sim = scene.sim
	var prefix := "res://.godot/home_shop_%d_" % Time.get_ticks_usec()
	sim.layout_path = prefix + "layout.cfg"
	sim.decor_path = prefix + "decor.cfg"
	root.add_child(scene)
	sim.set_process(false)
	sim.mode_btn.get_parent().add_child(store)
	store.setup(sim)
	store.picked.connect(func(id): events.append([id, store.visible]))
	store.stored_picked.connect(func(index): events.append([index, store.visible]))
	store.arrange.connect(func(): events.append(["배치", store.visible]))
	store.closed.connect(func(): events.append(["닫기", store.visible]))
	sim.money = 90000000
	store.open(0, [])
	assert(_button("보관함") == null)
	var seen := {}
	for tab in Goods.TABS.size():
		_button(Goods.TABS[tab]).pressed.emit()
		await process_frame
		var cards := _cards()
		assert(store.visible and not cards.is_empty())
		var last := 0
		for b: Button in cards:
			var id := String(b.name)
			var g: Dictionary = Goods.GOODS[id]
			assert(not seen.has(id) and g.tab == tab and g.price >= last)
			assert(not b.disabled and b.get_node("Price/Amount").text == sim._comma(g.price))
			assert(b.accessibility_name == g.name + " 동전 " + sim._comma(g.price))
			last = g.price
			seen[id] = true
		cards[0].pressed.emit()
		assert(events == [[String(cards[0].name), false]])
		events.clear()
		store.open(tab, [])
	assert(seen.size() == Goods.GOODS.values().filter(func(g): return not g.get("gift",false) and not g.get("merchant",false)).size())   # 한정 가구는 가게에 없다

	sim.money = 0
	sim.SW = 360.0
	sim.SH = 640.0
	store.open(0, ["piano", "cushion", "piano"])
	assert(store.size == Vector2(360, 640))
	for b in _cards(): assert(b.disabled)
	_cards()[0].pressed.emit()
	assert(events.is_empty() and store.visible)
	_button("보관함").pressed.emit()
	var stored := _cards()
	assert(stored.size() == 3 and stored[0].name == "cushion")
	for b in stored: assert(not b.disabled and not b.has_node("Price"))
	stored[2].pressed.emit()
	assert(events == [[2, false]])
	for title in ["배치", "닫기"]:
		events.clear()
		store.open(0, [])
		assert(_button("보관함") == null and not _cards().is_empty())
		_button(title).pressed.emit()
		assert(events == [[title, false]])
	print("HOME SHOP OK")
	quit()
