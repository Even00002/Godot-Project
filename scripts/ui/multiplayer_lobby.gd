# Titre: Multiplayer Lobby
# Auteur: ClaudeAI

extends Control

var _label: Label

func _ready() -> void:
	_label = $Label
	LANNetwork.peer_joined.connect(_refresh)
	LANNetwork.peer_left.connect(_refresh)
	LANNetwork.lobby_ready.connect(_refresh)
	LANNetwork.save_received.connect(_on_save_received)
	LANNetwork.save_acknowledged.connect(_on_save_acknowledged)
	_refresh()
	_refresh_save_status()
	$Start.visible = LANNetwork.is_host
	$Start.disabled = not _can_start()
	$Start.text = "START GAME"
	$Start.pressed.connect(_start)
	$Back.pressed.connect(_back)


func _refresh(_peer_id: int = -1) -> void:
	var lines: Array[String] = []
	for peer_id in LANNetwork.peer_names:
		lines.append("%s - %d" % [LANNetwork.peer_names[peer_id], peer_id])
	_label.text = "\n".join(lines)
	if LANNetwork.is_host:
		$Start.disabled = not _can_start()


func _can_start() -> bool:
	return LANNetwork.is_host and LANNetwork.peer_names.size() >= 1 and LANNetwork.peer_names.size() == LANNetwork.peer_saves.size()


func _refresh_save_status() -> void:
	if LANNetwork.is_host:
		$SaveStatus.text = "HOST SAVE READY"
	else:
		$SaveStatus.text = "SAVE SYNCED" if LANNetwork.save_synced else "SYNCING SAVE..."


func _on_save_received(_peer_id: int) -> void:
	_refresh()
	_refresh_save_status()


func _on_save_acknowledged() -> void:
	_refresh_save_status()


func _start() -> void:
	if _can_start():
		LANNetwork.start_game()


func _back() -> void:
	LANNetwork.disconnect_network()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

