extends "res://tools/test_floors.gd"

const OUT := "res://outputs/2층/"

func snap(id: String):
	for i in 8: await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	assert(img.save_png(OUT+id+".png")==OK)
	var switch=shop.floor_switch
	if switch.panel.visible:
		var rect: Rect2=switch.title.get_global_rect()
		var scale: Vector2=Vector2(img.get_size())/root.get_visible_rect().size
		var a=Vector2i((rect.position*scale).round())
		var b=Vector2i((rect.end*scale).round())
		var lo=b
		var hi=a
		for x in range(a.x,b.x):
			for y in range(a.y,b.y):
				var c=img.get_pixel(x,y)
				if minf(c.r,minf(c.g,c.b))>0.85:
					lo=lo.min(Vector2i(x,y))
					hi=hi.max(Vector2i(x+1,y+1))
		print(id," ",a," ",b," ",lo-a," ",b-hi)

func run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var cfg=ConfigFile.new()
	cfg.set_value("merchant","large_mart",true)
	cfg.set_value("wallet","money",20000000)
	cfg.set_value("calendar","weather","sun")
	cfg.set_value("calendar","elapsed",40.0)
	assert(cfg.save(prefix+"decor.cfg")==OK)
	await enter()
	shop.tutorial.enabled=false
	shop.front.wanted_up=false
	m.start_floor()
	await create_timer(0.6).timeout
	d.open_build_tab(0)
	await snap("공사중")
	d.modal.hide()
	m.tick(m.remaining)
	stock(place("shelf",Vector2i(0,0)))
	stock(place("shelf",Vector2i(0,0),2))
	var esc=place("escalator",Vector2i(4,-2))
	var lift=place("elevator",Vector2i(1,1))
	shop.front.wanted_up=false
	await create_timer(0.7).timeout
	await snap("1층")
	shop.floor_switch.change(1)
	await create_timer(0.8).timeout
	await snap("2층")
	shop.front.wanted_up=true
	shop.orbit_pitch=24
	await create_timer(0.8).timeout
	await snap("외관")
	shop.floor_switch.change(-1)
	await create_timer(0.8).timeout
	for f in [esc,lift]:
		sim._spawn_customer()
		var cu=sim.customers.back()
		cu.lift=f
		cu.floor=1
		cu.cell=sim.landing(f,1)
		cu.up=true
		cu.state="transfer"
		cu.path=[]
		sim.transit.step(sim,cu,1.8 if f==esc else 0.85)
		shop.close=true
		shop.pan=f.model.position
		shop.orbit_distance=14
		shop.orbit_yaw=20
		shop.frame_shop()
		await create_timer(0.7).timeout
		await snap(sim.label_of(f.kind))
	root.content_scale_size=Vector2i(360,640)
	root.size=Vector2i(540,960)
	await create_timer(0.8).timeout
	await snap("세로")
	quit()
