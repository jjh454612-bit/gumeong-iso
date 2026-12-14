extends SceneTree
# godot --headless --fixed-fps 32 --script res://tools/measure.gd
# Append -- --levels for the 24-month product report.
# Append -- 1214 for a different seed. Keep the main report for seed 42.

func _initialize():
	run.call_deferred()

func run():
	var shop = load("res://shop3d/shop.tscn").instantiate()
	shop.sim.regulars.free()
	shop.sim.free()
	var sim = load("res://tools/sales_meter.gd").new()
	shop.sim = sim
	var prefix = "res://.godot/measure_%d_" % OS.get_process_id()
	sim.layout_path = prefix+"layout.cfg"
	sim.decor_path = prefix+"decor.cfg"
	for path in [sim.layout_path,sim.decor_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
	sim.core = "--core" in OS.get_cmdline_user_args()
	sim.levels = "--levels" in OS.get_cmdline_user_args()
	sim.measuring_contest = "--contest" in OS.get_cmdline_user_args()
	if sim.measuring_contest: sim.run_seed = int(OS.get_cmdline_user_args()[0])
	if sim.core or sim.levels or sim.measuring_contest: seed(sim.run_seed)
	root.add_child(shop)
	# 냉장고 문을 열어 배송을 마치려면 매장 처리가 필요하다.
	shop.weather_fx.set_process(false)
	if not sim.core and not sim.levels and OS.get_cmdline_user_args().size(): sim.run_seed = int(OS.get_cmdline_user_args()[0])
	sim.full_run = "--full" in OS.get_cmdline_user_args()
	seed(sim.run_seed)
	assert(sim.money==1500 and sim.decor.gems==0)
	sim.play()
