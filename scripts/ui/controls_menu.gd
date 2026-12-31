# Titre: Menu des controles
# Auteur: ClaudeAI

extends Control

const ACTIONS := ["move_west", "move_east", "move_north", "move_south", "dash", "parry", "next_spell", "previous_spell", "interact", "pause"]
var _waiting: StringName


func _ready() -> void:
	var buttons := $Center/VBox/Actions.get_children()
	for i in ACTIONS.size():
		var button := buttons[i] as TextTextureButton
		var action = ACTIONS[i]
		button.pressed.connect(_wait_for_key.bind(action, button))
	$Center/VBox/Back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn"))
	$Reset.pressed.connect(_reset_controls)
	_refresh()


func _refresh() -> void:
	var buttons := $Center/VBox/Actions.get_children()
	for i in ACTIONS.size():
		var button := buttons[i] as TextTextureButton
		var action = ACTIONS[i]
		button.text = action + " - " + _key_name(action)


func _wait_for_key(action: StringName, button: TextTextureButton) -> void:
	_waiting = action
	button.text = action + " - PRESS KEY"


func _reset_controls() -> void:
	Settings.reset_controls()
	_refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if _waiting.is_empty() or not event.pressed:
		return
	Settings.set_keybind(_waiting, event.physical_keycode)
	_waiting = &""
	_refresh()


func _key_name(action: StringName) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			return OS.get_keycode_string(event.physical_keycode)
	return "NONE"


func _on_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
