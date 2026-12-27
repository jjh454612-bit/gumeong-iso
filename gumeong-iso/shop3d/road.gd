extends RefCounted
# 가게 앞 길의 차례 (대표님 2026-12-26: 차 겹침 금지)
# 움직이는 차가 하나라도 있으면 다음 차는 기다린다. 서 있는 차는 바깥 차선으로 비켜 간다.
const PASSED := 34.0   # 지나가는 차가 여기까지 가면 뒤에서 나와도 안 닿는다

## 지금 도로에서 움직이는 차가 있는지. me는 묻는 차
static func moving(shop, me: Node3D) -> bool:
	var sim = shop.sim
	if sim.investor.rolling and sim.investor.car.visible and me != sim.investor.car: return true
	if sim.merchant.rolling and sim.merchant.car.visible and me != sim.merchant.car: return true
	if shop.post.stage in ["coming","going"] and me != shop.post.truck: return true
	if shop.delivery.driving and me != shop.delivery.van: return true
	var ramp = shop.front.underground
	if ramp and ramp.car and ramp.car.visible and me != ramp.car and ramp.car.position.z > shop.front.sidewalk.road-2.9: return true
	return false

## 버스가 이 자리를 막는지. 버스와 같은 차선을 쓰는 차(투자자)는 버스가 다 지나간 뒤에
static func bus_near(shop, x: float, same_lane := false) -> bool:
	var line = shop.front.bus_line
	if line == null or line.bus == null or not line.bus.visible: return false
	var at: float = line.bus.position.x
	if same_lane: return line.stage != "out" or at > -70.0
	if line.stage == "stop" and line.clock > 5.0: return absf(at-x) < 10.0
	return line.stage != "out" or at > x-12.0

## 지금 나서도 되는지
static func clear(shop, me: Node3D, x: float, same_lane := false) -> bool:
	var passer = shop.traffic
	if passer and passer.car and passer.car.visible and passer.car.position.x < PASSED: return false
	return not moving(shop,me) and not bus_near(shop,x,same_lane)
