extends SceneTree

func _initialize() -> void:
	var game = load("res://main.gd").new()
	game._init_state()
	assert(game.money == 500 and game.stock["candy"] == 10)
	assert(game.unlocked_count() == 1)
	game.active_slot = 1
	game.SAVE_PATH = "res://test_slot_1.json"
	game.money = 1234
	game._save_game()
	game.SAVE_PATH = "res://test_slot_2.json"
	game.money = 5678
	game._save_game()
	game.SAVE_PATH = "res://test_slot_1.json"
	game._load_game()
	assert(game.money == 1234)
	var data = JSON.parse_string(FileAccess.get_file_as_string(game.SAVE_PATH))
	data["ts"] = Time.get_unix_time_from_system() - 10800
	var f = FileAccess.open(game.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()
	var reward = game._load_game()
	assert(reward["secs"] == 7200.0)
	assert(reward["sold"] == 10 and reward["earned"] == 1000)
	assert(game._load_game().is_empty())
	game.SAVE_PATH = "res://test_slot_2.json"
	game._load_game()
	assert(game.money == 5678)
	DirAccess.remove_absolute("res://test_slot_1.json")
	assert(FileAccess.file_exists("res://test_slot_2.json"))
	DirAccess.remove_absolute("res://test_slot_2.json")
	game.free()
	print("PASS: new game, isolated slots, 2h cap, no duplicate reward, isolated deletion")
	quit()
