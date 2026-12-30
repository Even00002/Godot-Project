extends Control

const ControlsScene := preload("res://scenes/ui/controls_menu.tscn")
var _save_panel: PanelContainer
var _selected_slot := -1

func _ready() -> void:
	$VBoxContainer.hide()
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	column.custom_minimum_size = Vector2(360, 0)
	add_child(column)
	_button(column, "SINGLEPLAYER", _open_save_panel)
	_button(column, "MULTIPLAYER", func(): pass)
	_button(column, "CONTROLS", func(): get_tree().change_scene_to_packed(ControlsScene))
	_button(column, "OPTIONS", _on_option_pressed)
	_button(column, "QUIT", _on_quit_pressed)


func _button(parent: Node, text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.pressed.connect(callback)
	parent.add_child(button)


func _open_save_panel() -> void:
	if is_instance_valid(_save_panel):
		_save_panel.queue_free()
	_save_panel = PanelContainer.new()
	_save_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(_save_panel)
	var column := VBoxContainer.new()
	_save_panel.add_child(column)
	_button(column, "LOAD LATEST SAVE", _load_latest)
	_button(column, "CREATE NEW SAVE", _create_save)
	var slots := Profile.list_slots()
	for i in 5:
		var label := "SAVE %d - %s" % [i + 1, "USED" if i in slots else "EMPTY"]
		_button(column, label, _select_slot.bind(i))
	_button(column, "LOAD SELECTED", _load_selected)
	_button(column, "DELETE SELECTED", _delete_selected)
	_button(column, "CLOSE", func(): _save_panel.queue_free())


func _select_slot(index: int) -> void:
	_selected_slot = index


func _load_latest() -> void:
	if Profile.load_latest():
		get_tree().change_scene_to_file("res://scenes/ui/shop_menu.tscn")


func _create_save() -> void:
	for i in 5:
		if not Profile.slot_exists(i) and Profile.create_slot(i):
			get_tree().change_scene_to_file("res://scenes/ui/shop_menu.tscn")
			return


func _load_selected() -> void:
	if _selected_slot >= 0 and Profile.load_slot(_selected_slot):
		get_tree().change_scene_to_file("res://scenes/ui/shop_menu.tscn")


func _delete_selected() -> void:
	if _selected_slot >= 0:
		Profile.delete_slot(_selected_slot)
		_open_save_panel()


func _on_option_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/options_menu.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()

