# Titre: Settings
# Auteur: ClaudeAI

## Options du joueur, sauvegardées entre deux lancements.
extends Node

const PATH := "user://settings.cfg"

var volume: float = 1.0 ## 0.0 à 1.0, appliqué au bus Master.
var music_enabled: bool = true
var blood_enabled: bool = true ## À consulter dans les fonctions de dégâts : Settings.blood_enabled
var screen_shake: bool = true
var touch_controls: bool = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
var keybinds: Dictionary = {}


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		volume = cfg.get_value("audio", "volume", volume)
		music_enabled = cfg.get_value("audio", "music", music_enabled)
		blood_enabled = cfg.get_value("game", "blood", blood_enabled)
		screen_shake = cfg.get_value("game", "screen_shake", screen_shake)
		touch_controls = cfg.get_value("game", "touch_controls", touch_controls)
		keybinds = cfg.get_value("controls", "keybinds", keybinds)
	_load_keybinds()
	set_volume(volume)


func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0)
	AudioServer.set_bus_volume_linear(0, volume)


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("audio", "music", music_enabled)
	cfg.set_value("game", "blood", blood_enabled)
	cfg.set_value("game", "screen_shake", screen_shake)
	cfg.set_value("game", "touch_controls", touch_controls)
	cfg.set_value("controls", "keybinds", keybinds)
	cfg.save(PATH)


func set_keybind(action: StringName, keycode: int) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)
	keybinds[String(action)] = keycode
	save()


func reset_controls() -> void:
	keybinds.clear()
	_reset_action(&"move_north", [KEY_W, KEY_UP])
	_reset_action(&"move_south", [KEY_S, KEY_DOWN])
	_reset_action(&"move_east", [KEY_D, KEY_RIGHT])
	_reset_action(&"move_west", [KEY_A, KEY_LEFT])
	_reset_action(&"melee_attack", [], [MOUSE_BUTTON_LEFT])
	_reset_action(&"previous_spell", [KEY_Q], [MOUSE_BUTTON_WHEEL_UP])
	_reset_action(&"next_spell", [KEY_E], [MOUSE_BUTTON_WHEEL_DOWN])
	_reset_action(&"spell_attack", [], [MOUSE_BUTTON_RIGHT])
	_reset_action(&"pause", [KEY_ESCAPE])
	_reset_action(&"dash", [KEY_SHIFT])
	_reset_action(&"parry", [KEY_SPACE])
	_reset_action(&"interact", [KEY_F])
	save()


func _reset_action(action: StringName, keys: Array[int], mouse_buttons: Array[int] = []) -> void:
	InputMap.action_erase_events(action)
	for keycode in keys:
		var event := InputEventKey.new()
		event.physical_keycode = keycode
		InputMap.action_add_event(action, event)
	for button_index in mouse_buttons:
		var event := InputEventMouseButton.new()
		event.button_index = button_index
		InputMap.action_add_event(action, event)


func _load_keybinds() -> void:
	for action in keybinds:
		var event := InputEventKey.new()
		event.physical_keycode = int(keybinds[action])
		InputMap.action_erase_events(action)
		InputMap.action_add_event(action, event)
