extends MultiMeshInstance3D
# 같은 물건을 한 번에 그린다 (대표님 2026-12-22: 진열대가 많아져도 안 끊기게).
# 자리(Node3D)는 예전 물건 모델처럼 보이고 숨기고 지울 수 있고, 여기서는 보이는 자리만 모아 그린다.

var slots := []
var inner := Transform3D.IDENTITY   # 자리에서 본 모양의 위치
var waiting := false

func setup(mesh: Mesh, offset: Transform3D) -> void:
	inner = offset
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func new_slot() -> Node3D:
	var slot := Node3D.new()
	add_child(slot)
	watch(slot)
	return slot

func watch(slot: Node3D) -> void:
	slots.append(slot)
	slot.visibility_changed.connect(_touch)
	slot.tree_exiting.connect(_touch)
	_touch()

func _touch() -> void:
	if waiting: return
	waiting = true
	refresh.call_deferred()

func refresh() -> void:
	waiting = false
	slots = slots.filter(func(s): return is_instance_valid(s) and not s.is_queued_for_deletion())
	if slots.is_empty():
		queue_free()
		return
	if multimesh.instance_count < slots.size(): multimesh.instance_count = slots.size()
	var shown := 0
	for slot in slots:
		if not slot.visible: continue
		multimesh.set_instance_transform(shown,slot.transform*inner)
		shown += 1
	multimesh.visible_instance_count = shown
