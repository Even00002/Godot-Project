# Titre: LAN Network
# Auteur: ClaudeAI

extends Node

signal peer_joined(peer_id: int)
signal peer_left(peer_id: int)
signal connection_failed
signal lobby_ready
signal save_received(peer_id: int)
signal save_acknowledged
signal game_starting

const PORT := 7777
const MAX_PEERS := 3

var is_host := false
var network_active := false
var selected_slot := -1
var peer_names: Dictionary = {}
var peer_saves: Dictionary = {}
var save_synced := false

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connection_failed.connect(func(): connection_failed.emit())
	multiplayer.connected_to_server.connect(_on_connected)


func host(port: int = PORT) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_server(port, MAX_PEERS)
	if error != OK:
		return error
	multiplayer.multiplayer_peer = peer
	is_host = true
	network_active = true
	peer_names[1] = "HOST"
	peer_saves[1] = _local_save_data()
	save_synced = true
	lobby_ready.emit()
	return OK


func join(address: String, port: int = PORT) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, port)
	if error != OK:
		return error
	multiplayer.multiplayer_peer = peer
	is_host = false
	network_active = true
	return OK


func disconnect_network() -> void:
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = null
	is_host = false
	network_active = false
	save_synced = false
	peer_names.clear()
	peer_saves.clear()


func _on_connected() -> void:
	peer_names[multiplayer.get_unique_id()] = "PLAYER"
	save_synced = false
	_send_save_data.rpc_id(1, _local_save_data())
	lobby_ready.emit()


func _on_peer_connected(peer_id: int) -> void:
	peer_names[peer_id] = "PLAYER %d" % peer_id
	if is_host:
		_receive_peer_list.rpc(peer_names)
		_receive_peer_save.rpc_id(peer_id, 1, peer_saves[1])
	peer_joined.emit(peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	peer_names.erase(peer_id)
	peer_saves.erase(peer_id)
	peer_left.emit(peer_id)


func _local_save_data() -> Dictionary:
	return {
		"slot": selected_slot,
		"player_name": Profile.player_name,
		"coins": Profile.coins,
		"owned": Profile.owned,
		"equipped": Profile.equipped,
		"skin": Profile.skin,
		"hair_color": Profile.hair_color,
		"eye_color": Profile.eye_color,
	}


func personal_save_data() -> Dictionary:
	return {
		"slot": selected_slot,
		"player_name": Profile.player_name,
		"coins": Profile.coins,
		"owned": Profile.owned,
		"equipped": Profile.equipped,
		"skin": Profile.skin,
		"hair_color": Profile.hair_color,
		"eye_color": Profile.eye_color,
		"achievements_stats": Achievements.stats,
		"achievements_unlocked": Achievements.unlocked,
	}


func get_peer_save(peer_id: int) -> Dictionary:
	return peer_saves.get(peer_id, {}) as Dictionary


func start_game() -> void:
	if not is_host:
		return
	_start_game.rpc()


func start_map(mode: GameMode, level_path: String) -> void:
	if not is_host:
		return
	_start_map.rpc(_serialize_mode(mode), level_path)


@rpc("authority", "call_local", "reliable")
func _start_game() -> void:
	game_starting.emit()
	get_tree().change_scene_to_file("res://scenes/ui/shop_menu.tscn")


@rpc("authority", "call_local", "reliable")
func _start_map(data: Dictionary, level_path: String) -> void:
	GameSession.mode = _deserialize_mode(data)
	GameSession.level = load(level_path) as PackedScene
	get_tree().change_scene_to_packed(preload("res://scenes/main.tscn"))


@rpc("any_peer", "call_remote", "reliable")
func _send_save_data(data: Dictionary) -> void:
	if not is_host:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	peer_saves[peer_id] = data
	peer_names[peer_id] = "PLAYER %d" % peer_id
	save_received.emit(peer_id)
	_receive_peer_save.rpc(peer_id, data)
	_save_ack.rpc_id(peer_id)


@rpc("authority", "call_remote", "reliable")
func _save_ack() -> void:
	save_synced = true
	save_acknowledged.emit()


func send_personal_stat(peer_id: int, stat: StringName, amount: int = 1) -> void:
	if not is_host:
		return
	if peer_id == 1:
		Achievements.increment_stat(stat, amount)
	else:
		_personal_stat.rpc_id(peer_id, stat, amount)


@rpc("authority", "call_remote", "reliable")
func _personal_stat(stat: StringName, amount: int) -> void:
	Achievements.increment_stat(stat, amount)


@rpc("authority", "call_remote", "reliable")
func _receive_peer_list(names: Dictionary) -> void:
	peer_names.clear()
	for peer_id in names:
		peer_names[int(peer_id)] = names[peer_id]
	lobby_ready.emit()


@rpc("authority", "call_remote", "reliable")
func _receive_peer_save(peer_id: int, data: Dictionary) -> void:
	peer_saves[peer_id] = data


func _serialize_mode(mode: GameMode) -> Dictionary:
	var data := {}
	for property in mode.get_property_list():
		var name := String(property.name)
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		if property.type in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING]:
			data[name] = mode.get(name)
	var resource_arrays := ["endless_enemyPool", "endless_bossPool", "enemyPool", "bossPool", "waves", "miniBossPool"]
	for name in resource_arrays:
		data[name] = (mode.get(name) as Array).map(func(resource): return resource.resource_path)
	data["bossWaves"] = mode.bossWaves.duplicate()
	return data


func _deserialize_mode(data: Dictionary) -> GameMode:
	var mode := GameMode.new()
	for name in data:
		if name == "bossWaves":
			for value in data[name]:
				mode.bossWaves.append(int(value))
		elif name in ["endless_enemyPool", "endless_bossPool", "enemyPool", "bossPool", "waves", "miniBossPool"]:
			_load_mode_array(mode, name, data[name])
		else:
			mode.set(name, data[name])
	return mode


func _load_mode_array(mode: GameMode, name: String, paths: Array) -> void:
	match name:
		"endless_enemyPool", "endless_bossPool", "enemyPool", "bossPool", "miniBossPool":
			var pool: Array[Enemy] = []
			for path in paths:
				var resource := load(path) as Enemy
				if resource != null:
					pool.append(resource)
			mode.set(name, pool)
		"waves":
			var waves: Array[Wave] = []
			for path in paths:
				var resource := load(path) as Wave
				if resource != null:
					waves.append(resource)
			mode.waves = waves

