extends Node

var SETTINGS := "user://shop_audio.cfg"   # 단추를 다 누르는 시험은 다른 곳에 적는다
const LEVELS := {
	"click": -9, "register": -10, "coin": -13, "bell": -14,
	"box": -8, "pop": -5, "jingle": -12,
	"gem": -9,
	"truck_in": -8, "truck_out": -8, "sport_in": -9, "sport_out": -9,
	# 지나가는 차와 강화 (코덱스, 대표님 2026-12-26)
	"car_pass": -14, "heavy_pass": -13, "sport_pass": -11,
	"up_charge": -12, "up_hit": -9, "up_fail": -11, "up_max": -10,
}
const RAIN_DB := -16.0
const TRACKS := ["bgm_open","bgm_shop","bgm_night","bgm_home"]   # 코덱스 작곡 (대표님 2026-12-24)
const MUSIC_DB := -15.0
var music_on := true
var effects_on := true
var music_volume := 70    # 0~100 (설정 슬라이더)
var effects_volume := 70
var quality := 2         # 화질 0 낮음, 1 중간, 2 높음
var auto_quality := true  # 설정에서 화질을 직접 고르기 전까지 폰에 맞춰 낮춘다
var fps := 30
var started := false
var night := false
var place := "open"        # 오프닝 open, 가게 shop, 집 home
var music: Array[AudioStreamPlayer] = []
var effects := {}
var fade: Tween
var rain: AudioStreamPlayer
var rain_level := 0.0      # 0~1, 날씨가 알려 준다

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) == OK:
		music_on = cfg.get_value("audio","music",true)
		effects_on = cfg.get_value("audio","effects",true)
		music_volume = clampi(cfg.get_value("audio","music_volume",70),0,100)
		effects_volume = clampi(cfg.get_value("audio","effects_volume",70),0,100)
		quality = clampi(cfg.get_value("video","quality",2),0,2)
		auto_quality = cfg.get_value("video","auto",quality == 2)
		fps = 60 if cfg.get_value("video","fps",30) == 60 else 30
	Engine.max_fps = fps
	for track in TRACKS:
		music.append(_player(track,-80))
	for id in LEVELS:
		effects[id] = _player(id,LEVELS[id])
	rain = _player("rain",-80)
	rain.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	rain.stream.loop_end = roundi(rain.stream.get_length()*rain.stream.mix_rate)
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

## 곡을 바꾼다: 오프닝, 가게, 집
func set_place(value: String) -> void:
	if place == value: return
	place = value
	_mix(1.2)
	set_rain(rain_level)

## 오프닝은 화면을 누르기 전부터 흐른다
func start_opening() -> void:
	place = "open"
	started = true
	_mix(0.3)

func _track() -> int:
	return 0 if place == "open" else (3 if place == "home" else (2 if night else 1))

func _mix(seconds: float) -> void:
	if not started: return
	if fade: fade.kill()
	fade = create_tween().set_parallel().set_ignore_time_scale(true)
	for i in music.size():
		var player := music[i]
		var active := music_on and i == _track()
		if active and not player.playing: player.play()
		if not player.playing: continue
		var gain := db_to_linear(MUSIC_DB) * _scale(music_volume) if active and music_volume > 0 else 0.0001
		fade.tween_property(player,"volume_linear",gain,seconds)
		if not active: fade.tween_callback(player.stop).set_delay(seconds)

func play(id: String) -> void:
	if not started or not effects_on: return
	var player: AudioStreamPlayer = effects.get(id)
	if player == null: return
	if not player.playing: player.play()

## 빗소리: 비가 오는 만큼, 집 안에서는 절반
func set_rain(level: float) -> void:
	rain_level = level
	var gain := level*(0.5 if place == "home" else 1.0)*_scale(effects_volume) if started and effects_on else 0.0
	if gain <= 0.001:
		if rain.playing: rain.stop()
		return
	rain.volume_linear = db_to_linear(RAIN_DB)*gain
	if not rain.playing: rain.play(randf()*rain.stream.get_length())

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
		set_rain(rain_level)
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
		set_rain(rain_level)
	save_settings()

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio","music",music_on)
	cfg.set_value("audio","effects",effects_on)
	cfg.set_value("audio","music_volume",music_volume)
	cfg.set_value("audio","effects_volume",effects_volume)
	cfg.set_value("video","quality",quality)
	cfg.set_value("video","auto",auto_quality)
	cfg.set_value("video","fps",fps)
	if cfg.save(SETTINGS) != OK: push_warning("설정 저장 실패")
