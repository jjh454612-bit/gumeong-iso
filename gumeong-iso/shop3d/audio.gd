extends Node

const SETTINGS := "user://shop_audio.cfg"
const LEVELS := {
	"click": -10, "register": -14, "coin": -18, "bell": -19,
	"box": -12, "pop": -5, "unlock": -16, "jingle": -19,
	"gem": -12, "platform": -14,
	"truck_in": -8, "truck_out": -8, "sport_in": -9, "sport_out": -9,
}
var music_on := true
var effects_on := true
var music_volume := 70    # 0~100 (설정 슬라이더)
var effects_volume := 70
var quality := 2         # 화질 0 낮음, 1 중간, 2 높음
var fps := 30
var started := false
var night := false
var music: Array[AudioStreamPlayer] = []
var effects := {}
var fade: Tween

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) == OK:
		music_on = cfg.get_value("audio","music",true)
		effects_on = cfg.get_value("audio","effects",true)
		music_volume = clampi(cfg.get_value("audio","music_volume",70),0,100)
		effects_volume = clampi(cfg.get_value("audio","effects_volume",70),0,100)
		quality = clampi(cfg.get_value("video","quality",2),0,2)
		fps = 60 if cfg.get_value("video","fps",30) == 60 else 30
	Engine.max_fps = fps
	for track in ["bgm_title","night"]:
		music.append(_player(track,-80))
	for id in LEVELS:
		effects[id] = _player(id,LEVELS[id])
	_apply_effects_volume()
	get_tree().node_added.connect(_listen)

func _player(id: String, db: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load("res://audio/" + id + ".wav")
	player.volume_db = db
	add_child(player)
	return player

func _listen(node: Node) -> void:
	if node is BaseButton and not node.pressed.is_connected(play.bind("click")):
		node.pressed.connect(play.bind("click"))

func _input(event: InputEvent) -> void:
	if (event is InputEventScreenTouch or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)) and event.pressed:
		started = true
		set_process_input(false)
		_mix(0.6)

func set_night(value: bool) -> void:
	if night == value: return
	night = value
	_mix(3.0)

func _mix(seconds: float) -> void:
	if not started: return
	if fade: fade.kill()
	fade = create_tween().set_parallel().set_ignore_time_scale(true)
	for i in music.size():
		var player := music[i]
		var active := music_on and i == int(night)
		if active and not player.playing: player.play()
		if not player.playing: continue
		var gain := db_to_linear(-17.0 if i == 0 else -18.0) * _scale(music_volume) if active and music_volume > 0 else 0.0001
		fade.tween_property(player,"volume_linear",gain,seconds)
		if not active: fade.tween_callback(player.stop).set_delay(seconds)

func play(id: String) -> void:
	if not started or not effects_on: return
	var player: AudioStreamPlayer = effects[id]
	if not player.playing: player.play()

func toggle(is_music: bool) -> void:
	if is_music:
		music_on = not music_on
		_mix(0.2)
	else:
		effects_on = not effects_on
		if not effects_on:
			for player in effects.values(): player.stop()
		else:
			play("click")
	save_settings()

## 슬라이더 값(0~100)을 소리 크기 배율로. 70이 원래 크기
func _scale(volume: int) -> float:
	return pow(volume / 70.0, 2.0)

func _apply_effects_volume() -> void:
	for id in effects:
		effects[id].volume_db = LEVELS[id] + (linear_to_db(_scale(effects_volume)) if effects_volume > 0 else -80.0)

func set_volume(is_music: bool, volume: int) -> void:
	if is_music:
		music_volume = clampi(volume,0,100)
		_mix(0.05)
	else:
		effects_volume = clampi(volume,0,100)
		_apply_effects_volume()
	save_settings()

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio","music",music_on)
	cfg.set_value("audio","effects",effects_on)
	cfg.set_value("audio","music_volume",music_volume)
	cfg.set_value("audio","effects_volume",effects_volume)
	cfg.set_value("video","quality",quality)
	cfg.set_value("video","fps",fps)
	if cfg.save(SETTINGS) != OK: push_warning("설정 저장 실패")
