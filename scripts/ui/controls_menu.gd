# Titre: Menu des controles
# Auteur: ClaudeAI

extends Control

const ACTIONS := ["move_west", "move_east", "move_north", "move_south", "melee_attack", "spell_attack", "dash", "parry", "next_spell", "previous_spell", "interact", "pause"]
var _waiting: StringName


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	for child in get_children():
		child.queue_free()
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(column)
	for action in ACTIONS:
		var button := Button.new()
		button.text = action + " - " + _key_name(action)
		button.pressed.connect(_wait_for_key.bind(action, button))
		column.add_child(button)
	var back := Button.new()
	back.text = "BACK"
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn"))
	column.add_child(back)


func _wait_for_key(action: StringName, button: Button) -> void:
	_waiting = action
	button.text = action + " - PRESS KEY"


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
