extends Control

const ControlsScene := preload("res://scenes/ui/controls_menu.tscn")
const MultiplayerScene := preload("res://scenes/ui/multiplayer_menu.tscn")
var _save_panel: PanelContainer
var _selected_slot := -1

func _ready() -> void:
	DiscordManager.set_main_menu()
	$Center/VBox/Singleplayer.pressed.connect(_open_save_panel)
	$Center/VBox/Multiplayer.pressed.connect(func(): get_tree().change_scene_to_packed(MultiplayerScene))
	$Center/VBox/Controls.pressed.connect(func(): get_tree().change_scene_to_packed(ControlsScene))
	$Center/VBox/Options.pressed.connect(_on_option_pressed)
	$Center/VBox/Quit.pressed.connect(_on_quit_pressed)
	$SavePanel/Column/LoadLatest.pressed.connect(_load_latest)
	$SavePanel/Column/CreateNew.pressed.connect(_create_save)
	$SavePanel/Column/LoadSelected.pressed.connect(_load_selected)
	$SavePanel/Column/DeleteSelected.pressed.connect(_delete_selected)
	$SavePanel/Column/Close.pressed.connect(func(): $SavePanel.hide())
	$SavePanel.hide()


func _button(parent: Node, text: String, callback: Callable) -> void:
	var button := TextTextureButton.new()
	button.text = text
	button.pressed.connect(callback)
	parent.add_child(button)


func _open_save_panel() -> void:
	_save_panel = $SavePanel
	for child in $SavePanel/Column/Slots.get_children():
		child.queue_free()
	var slots := Profile.list_slots()
	for i in 5:
		var label := "SAVE %d - %s" % [i + 1, "USED" if i in slots else "EMPTY"]
		var button := TextTextureButton.new()
		button.text = label
		button.pressed.connect(_select_slot.bind(i))
		$SavePanel/Column/Slots.add_child(button)
	_save_panel.show()


func _select_slot(index: int) -> void:
	_selected_slot = index


func _load_latest() -> void:
	if Profile.load_latest():
		get_tree().change_scene_to_file("res://scenes/ui/shop_menu.tscn")


func _create_save() -> void:
	var name_panel := ConfirmationDialog.new()
	name_panel.dialog_text = "Character name:"
	var name_edit := LineEdit.new()
	name_edit.text = "Player"
	name_panel.add_child(name_edit)
	name_panel.confirmed.connect(func():
		Profile.player_name = name_edit.text.strip_edges()
		if Profile.player_name.is_empty():
			Profile.player_name = "Player"
		_create_save_slot()
		name_panel.queue_free())
	add_child(name_panel)
	name_panel.popup_centered()


func _create_save_slot() -> void:
	for i in 5:
		if not Profile.slot_exists(i) and Profile.create_slot(i, Profile.player_name):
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
