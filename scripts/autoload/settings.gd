# Titre: Settings
# Auteur: ClaudeAI

## Options du joueur, sauvegardées entre deux lancements.
extends Node

const PATH := "user://settings.cfg"

var volume: float = 1.0 ## 0.0 à 1.0, appliqué au bus Master.
var music_enabled: bool = true
var blood_enabled: bool = true ## À consulter dans les fonctions de dégâts : Settings.blood_enabled
var touch_controls: bool = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
var keybinds: Dictionary = {}


func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		volume = cfg.get_value("audio", "volume", volume)
		music_enabled = cfg.get_value("audio", "music", music_enabled)
		blood_enabled = cfg.get_value("game", "blood", blood_enabled)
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


func _load_keybinds() -> void:
	for action in keybinds:
		var event := InputEventKey.new()
		event.physical_keycode = int(keybinds[action])
		InputMap.action_erase_events(action)
		InputMap.action_add_event(action, event)
