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
	for track in ["bgm_title","night"]:
		music.append(_player(track,-80))
	for id in LEVELS:
		effects[id] = _player(id,LEVELS[id])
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
		var gain := db_to_linear(-17.0 if i == 0 else -18.0) if active else 0.0001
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
	var cfg := ConfigFile.new()
	cfg.set_value("audio","music",music_on)
	cfg.set_value("audio","effects",effects_on)
	if cfg.save(SETTINGS) != OK: push_warning("소리 설정 저장 실패")
