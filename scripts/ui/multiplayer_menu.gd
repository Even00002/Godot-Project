# Titre: Multiplayer Menu
# Auteur: ClaudeAI

extends Control

const LobbyScene := preload("res://scenes/ui/multiplayer_lobby.tscn")

var _selected_slot := -1
var _join_panel: PanelContainer

func _ready() -> void:
	$Center/VBox/Host.pressed.connect(_host)
	$Center/VBox/Join.pressed.connect(_open_join)
	for i in 5:
		var label := "SAVE %d - %s" % [i + 1, "USED" if Profile.slot_exists(i) else "EMPTY"]
		var button := $Center/VBox.get_node("Save%d" % (i + 1)) as TextTextureButton
		button.text = label
		button.pressed.connect(_select_slot.bind(i))
	$Center/VBox/LoadSelected.pressed.connect(_load_selected)
	$Center/VBox/Back.pressed.connect(_back)
	$JoinPanel/Column/Connect.pressed.connect(_join.bind($JoinPanel/Column/IP, $JoinPanel/Column/Port))
	$JoinPanel/Column/Cancel.pressed.connect(func(): $JoinPanel.hide())
	$JoinPanel.hide()


func _button(parent: Node, text: String, callback: Callable) -> void:
	var button := TextTextureButton.new()
	button.text = text
	button.pressed.connect(callback)
	parent.add_child(button)


func _select_slot(index: int) -> void:
	_selected_slot = index


func _load_selected() -> void:
	if _selected_slot >= 0 and Profile.load_slot(_selected_slot):
		LANNetwork.selected_slot = _selected_slot


func _host() -> void:
	if LANNetwork.selected_slot < 0:
		return
	if LANNetwork.host() == OK:
		get_tree().change_scene_to_packed(LobbyScene)


func _open_join() -> void:
	_join_panel = $JoinPanel
	_join_panel.show()


func _join(ip: LineEdit, port: LineEdit) -> void:
	if LANNetwork.selected_slot < 0:
		return
	var port_value := port.text.to_int()
	if ip.text.strip_edges().is_empty() or port_value <= 0 or port_value > 65535:
		return
	if LANNetwork.join(ip.text.strip_edges(), port_value) == OK:
		get_tree().change_scene_to_packed(LobbyScene)


func _back() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
