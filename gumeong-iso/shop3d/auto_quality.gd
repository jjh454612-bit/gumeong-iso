extends Node
# 화질 자동 (2026-12-26): 폰에서 화면이 끊기면 화질을 한 단계씩 낮춘다. 설정에서 직접 고르면 더는 손대지 않는다.
const WINDOW := 3.0      # 한 번 재는 시간(초)
const SLOW := 0.8        # 목표 프레임의 이만큼도 안 나오면 느린 것
const STRIKES := 3       # 잇달아 이만큼 느리면 낮춘다
var shop
var frames := 0
var began := 0
var strikes := 0

func setup(game) -> void:
	shop = game
	name = "AutoQuality"
	shop.add_child(self)
	set_process(OS.has_feature("mobile") and ShopAudio.auto_quality)
	began = Time.get_ticks_usec()

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_RESUMED,NOTIFICATION_APPLICATION_FOCUS_IN]: _again()

func _again() -> void:
	frames = 0
	began = Time.get_ticks_usec()

func _process(_dt: float) -> void:
	if not ShopAudio.auto_quality or ShopAudio.quality == 0:
		set_process(false)
		return
	if get_tree().paused or shop.sim.closed:   # 밤을 빨리 돌리는 동안은 안 잰다
		_again()
		return
	frames += 1
	var spent := (Time.get_ticks_usec()-began)/1000000.0
	if spent < WINDOW: return
	judge(frames/spent)
	_again()

func judge(rate: float) -> void:
	strikes = strikes+1 if rate < ShopAudio.fps*SLOW else 0
	if strikes < STRIKES: return
	strikes = 0
	ShopAudio.quality -= 1
	ShopAudio.save_settings()
	shop.apply_quality(ShopAudio.quality)
