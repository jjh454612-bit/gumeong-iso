extends Node
## 옛날 오락기와 인형뽑기 (대표님 2026-12-26: "그 오락기 있으면 좋을듯… 인형뽑기도").
## 물건을 산 손님이 가끔 한 판 하고 동전을 넣고 간다.
const GAMES := {"arcade":[100,5.5],"claw_machine":[300,5.0]}   # 한 판 값, 걸리는 시간(초)
const CHANCE := 0.35      # 산 손님이 한 판 할 확률
const WIN := 0.25         # 인형을 뽑을 확률
const SEAT := Vector3(0,0.75,1.0)   # 목욕탕 의자 윗면 (tools/build_arcade.py)
const SCREEN := preload("res://shop3d/arcade_screen.gdshader")
var sim
var shop
var count := 0            # 한 판 하고 간 손님 수 (시험용)
var running := []         # 지금 하는 손님들
var clock := 0.0

func setup(game) -> void:
	shop = game
	sim = game.sim

## 비어 있는 기계 하나. 없으면 빈 사전
func pick() -> Dictionary:
	if randf() >= CHANCE: return {}
	var free: Array = sim.furniture.filter(func(f): return GAMES.has(f.kind) and f.get("floor",1)==1 and not sim.customers.any(func(cu): return is_same(cu.get("use"),f)))
	return {} if free.is_empty() else free.pick_random()

func seconds(cu: Dictionary) -> float: return GAMES[cu.use.kind][1]

func begin(cu: Dictionary) -> void:
	cu.won = cu.use.kind=="claw_machine" and randf()<WIN
	cu.game = cu.use
	running.append(cu)
	_light(cu.use,true)

func finish(cu: Dictionary) -> void:
	count += 1
	var fee: int = GAMES[cu.use.kind][0]
	sim.money += fee
	sim.records.service(fee)
	sim._refresh_money_label()
	shop.fly_reward(cu.pos,sim.money_label,fee,Color("ffd447"),ShopAudio.play.bind("coin"))
	if cu.use.kind=="claw_machine": sim._say(cu,"뽑았다!" if cu.won else ["아까워…","한 번만 더…"].pick_random())
	elif randf()<0.4: sim._say(cu,["재밌다!","아, 죽었네…"].pick_random())
	sim._save_stock()

func _light(f: Dictionary, on: bool) -> void:
	if not is_instance_valid(f.get("model")) or f.kind!="arcade": return
	var screen: MeshInstance3D = f.model.find_child("arcade_Screen",true,false)
	if not on:
		screen.material_override = null
		return
	var look := ShaderMaterial.new()
	look.shader = SCREEN
	screen.material_override = look

func _process(dt: float) -> void:
	if running.is_empty(): return
	clock += dt
	for cu in running.duplicate():
		var f = cu.get("game")
		if cu.state!="use" or not is_same(cu.get("use"),f):
			running.erase(cu)
			_light(f,false)
			_claw(f,0.0,false)
			cu.erase("game")
			cu.erase("won")
		elif f.kind=="claw_machine": _claw(f,1.0-cu.wait/seconds(cu),cu.won)

## 집게: 옆으로 갔다가 내려가 집고, 올라와서 제자리로. 뽑았으면 인형이 매달려 온다
func _claw(f: Dictionary, at: float, won: bool) -> void:
	if f.kind!="claw_machine" or not is_instance_valid(f.get("model")): return
	var claw: Node3D = f.model.find_child("claw_machine_Claw",true,false)
	var doll: Node3D = f.model.find_child("claw_machine_Prize",true,false)
	if not f.has("claw_home"):
		f.claw_home = claw.position
		f.doll_home = doll.position
	var home: Vector3 = f.claw_home
	var over := Vector3(f.doll_home.x,home.y,f.doll_home.z)
	var low: float = maxf(0.0,home.y-claw_length(claw)-f.doll_home.y)
	var side := smoothstep(0.0,0.35,at)-smoothstep(0.72,0.95,at)
	var down := smoothstep(0.38,0.52,at)-smoothstep(0.56,0.7,at)
	# 먼저 옆으로 훑어보고 인형 위로 온다
	var look := smoothstep(0.02,0.16,at)*(1.0-smoothstep(0.2,0.36,at))
	claw.position = home.lerp(over,side)+Vector3.RIGHT*0.7*look-Vector3.UP*low*down
	doll.position = f.doll_home
	if won and at>0.54: doll.position = claw.position-Vector3.UP*(home.y-low-f.doll_home.y)
	doll.visible = not won or at<0.96

func claw_length(claw: MeshInstance3D) -> float: return -claw.get_aabb().position.y
