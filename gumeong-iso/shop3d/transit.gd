extends RefCounted

const HEIGHT := 6.81
# 1층 쇼핑 뒤 추가 방문 확률. 엘리베이터는 한 번에 두 명까지 동승.
const ESC_CHANCE := 0.72
const LIFT_CHANCE := 0.32

func link(sim, base: int) -> Dictionary:
	var result := {}
	for f in sim.furniture:
		if f.kind not in sim.LIFTS or f.floor!=base: continue
		if f.kind=="escalator": return f
		result=f
	return result

func connected(sim, level: int) -> bool:
	for base in range(1,level):
		if link(sim,base).is_empty(): return false
	return true

func plan(sim, cu: Dictionary, previous: String) -> bool:
	var here: int = cu.get("floor",1)
	if cu.state=="in" and cu.shelf.floor!=here:
		route(sim,cu,cu.shelf.floor,"in")
		return true
	if cu.state=="exit" and previous!="pay" and here>1:
		route(sim,cu,1,"exit")
		return true
	if cu.state!="topay": return false
	if here==1 and previous=="pick" and not cu.has("visited"):
		var first := link(sim,1)
		if first.is_empty() or randf()>=(ESC_CHANCE if first.kind=="escalator" else LIFT_CHANCE): return false
		var targets := []
		for f in sim.furniture:
			if f.get("floor",1)<=1 or not connected(sim,f.floor): continue
			if f.has("slots") and not sim._stocked_slots(f).is_empty():
				if f.storage!="umbrella" or sim.weather in ["rain","snow"]: targets.append(f)
			elif f.has("employee") and sim.staff.manned(f): targets.append(f)
		if targets.is_empty(): return false
		var target: Dictionary = targets.pick_random()
		if target.has("slots"): cu.shelf=target
		route(sim,cu,target.floor,"in" if target.has("slots") else "topay")
		return true
	if here>1:
		checkout(sim,cu)
		return true
	return false

func checkout(sim,cu: Dictionary) -> void:
	if sim.stalls.begin(sim,cu): return
	var desk: Dictionary = sim.staff.idle_desk(cu.floor)
	if desk.is_empty():
		route(sim,cu,1,"topay")
	else:
		cu.register=desk
		cu.state="topay"
		sim._go(cu,sim._stand_cell(desk))

func route(sim,cu: Dictionary,destination: int,after: String) -> void:
	var here: int = cu.get("floor",1)
	cu.floor=here
	cu.destination=destination
	cu.after=after
	cu.up=destination>here
	cu.lift=link(sim,here if cu.up else here-1)
	cu.state="transfer"
	sim._go(cu,sim.landing(cu.lift,here))

func step(sim,cu: Dictionary,dt: float) -> void:
	var f: Dictionary = cu.lift
	var stairs: bool = f.kind=="escalator"
	if cu.state=="transfer":
		var riders: Array = sim.customers.filter(func(c): return c.state=="ride" and is_same(c.get("lift"),f))
		if not riders.is_empty():
			if stairs:
				if riders.any(func(c): return c.up==cu.up and c.ride_time<0.65): return
			elif riders.size()>=2 or riders[0].up!=cu.up or riders[0].ride_time>0.6: return
		cu.ride_time=0.0 if stairs or riders.is_empty() else riders[0].ride_time
		cu.state="ride"
	cu.ride_time+=dt
	var t: float = cu.ride_time
	var duration := 4.0 if stairs else 5.4
	var progress := clampf((t-0.6)/2.8,0,1) if stairs else smoothstep(1.7,3.7,t)
	var y := progress if cu.up else 1.0-progress
	var shop = sim.get_parent()
	var base: Vector3 = shop.furniture_position(f.kind,f.cell,f.turn)+Vector3.UP*HEIGHT*(f.floor-1)
	var local := Vector3(-1.4 if cu.up else 1.4,HEIGHT*y,5-10*y) if stairs else Vector3(0,HEIGHT*y,1)
	var p := base+local.rotated(Vector3.UP,f.turn*PI/2)
	var next: int = cu.floor+(1 if cu.up else -1)
	var start: Vector3 = shop.cell_position(cu.cell)+Vector3.UP*HEIGHT*(cu.floor-1)
	var finish: Vector3 = shop.cell_position(sim.landing(f,next))+Vector3.UP*HEIGHT*(next-1)
	var enter := clampf(t/0.6,0,1) if stairs else smoothstep(0.55,1.15,t)
	var leave := clampf((t-3.4)/0.6,0,1) if stairs else smoothstep(4.25,4.85,t)
	cu.ride_pos=start.lerp(p,enter).lerp(finish,leave)
	if t<duration: return
	cu.floor=next
	cu.visited=maxi(next,cu.get("visited",1))
	cu.cell=sim.landing(f,next)
	cu.pos=Vector2(cu.cell)
	cu.erase("ride_pos")
	cu.erase("lift")
	sim.astar=sim.grids[next]
	sim.shopping_floor=next
	if next!=cu.destination:
		route(sim,cu,cu.destination,cu.after)
		return
	cu.state=cu.after
	if cu.state=="in": sim._go(cu,sim._stand_cell(cu.shelf))
	elif cu.state=="exit": sim._go(cu,sim.DOOR)
	elif next>1: checkout(sim,cu)

func build(shop,f: Dictionary,parent: Node) -> void:
	f.model=shop.model(f.kind,parent)
	if f.kind=="elevator":
		var upper: Node3D = f.model.duplicate()
		f.model.add_child(upper)
		upper.position.y=HEIGHT
		f.upper=upper
		return
	f.steps=[]
	for name in ["up","down"]:
		var source: Node3D = f.model.get_node(name)
		for i in 24:
			var tread: Node3D = source if i==0 else source.duplicate()
			if i!=0: f.model.add_child(tread)
			f.steps.append(tread)
	animate(shop,f)

func animate(shop,f: Dictionary) -> void:
	if f.kind=="escalator":
		for i in f.steps.size():
			var phase := fposmod(float(i%24)/24+shop.elapsed*(1 if i<24 else -1)/2.8,1)
			f.steps[i].position.z=5-10*phase
			f.steps[i].position.y=HEIGHT*phase-0.15
		return
	for part in [f.model,f.upper]:
		var open := 0.0
		for cu in shop.sim.customers:
			if cu.state!="ride" or not is_same(cu.get("lift"),f): continue
			var t: float = cu.ride_time if cu.up==is_same(part,f.model) else 5.4-cu.ride_time
			open=maxf(open,smoothstep(0,0.55,t)*(1-smoothstep(1.15,1.7,t)))
		part.get_node("doorL").position.x=-0.65-open*1.22
		part.get_node("doorR").position.x=0.65+open*1.22
