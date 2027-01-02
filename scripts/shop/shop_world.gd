# Titre: Monde du shop
# Auteur: ClaudeAI

extends Node2D

const WardrobeScene := preload("res://scenes/ui/shop_wardrobe.tscn")
const TouchControls := preload("res://scripts/ui/touch_controls.gd") ## Les mêmes qu'en partie.
const PlayerScene := preload("res://scenes/player/player_char.tscn")
const PlayerNetworkSync := preload("res://scripts/player/player_network_sync.gd")
const REASON := &"shop_wardrobe"

var _wardrobe: Control
var local_player: CharacterBody2D
var _status_labels: Dictionary = {}

@onready var message: Label = $Message


func _ready() -> void:
	DiscordManager.set_shop()
	add_to_group(&"ShopWorld")
	message.hide()
	await _setup_multiplayer_players()
	if local_player == null:
		push_warning("ShopWorld has no local player")
		return
	Profile.apply_to(local_player.get_node_or_null("Visual") as Node2D)
	
	# La caméra couvre le shop et la salle d'entraînement, à gauche.
	var camera := local_player.get_node_or_null("PlayerCam") as Camera2D
	if camera != null:
		camera.limit_left = -1152
		camera.limit_right = 1152
		camera.limit_top = 0
		camera.limit_bottom = 648
		camera.make_current()
		camera.reset_smoothing()
	
	# L'infobulle ne doit pas tourner avec le joueur.
	var prompt := local_player.get_node_or_null("Prompt") as Label
	if prompt != null:
		prompt.top_level = true
		prompt.size = Vector2(360, 25)
		prompt.z_index = 10
	
	# Le message reste à l'écran quand la caméra bouge.
	var hud := CanvasLayer.new()
	add_child(hud)
	message.reparent(hud, false)
	_create_status_hud()
	
	if Settings.touch_controls:
		var layer := CanvasLayer.new()
		add_child(layer)
		var touch := TouchControls.new()
		touch.player = local_player
		layer.add_child(touch)


func _process(_delta: float) -> void:
	_update_name_labels()
	_update_status_hud()
	if not is_instance_valid(local_player):
		return
	var target: Node2D = local_player.nearest_interactable()
	var prompt := local_player.get_node_or_null("Prompt") as Label
	if prompt == null:
		return
	prompt.global_position = local_player.global_position + Vector2(-180, -65)
	prompt.visible = target != null
	if target == null:
		return
	var key := "USE" if Settings.touch_controls else _interact_key()
	if "prompt" in target:
		prompt.text = "%s - %s" % [key, target.prompt]
	elif target.is_in_group(&"WeaponPickups"):
		prompt.text = "%s - %s" % [key, target.weapon_data.weaponName]


func _interact_key() -> String:
	for event in InputMap.action_get_events("interact"):
		if event is InputEventKey:
			return OS.get_keycode_string(event.physical_keycode)
	return "?"


func open_wardrobe() -> void:
	DiscordManager.set_changing_clothes()
	if is_instance_valid(_wardrobe):
		return
	_wardrobe = WardrobeScene.instantiate()
	_wardrobe.wardrobe_only = true
	_wardrobe.closed.connect(_close_wardrobe)
	var layer := CanvasLayer.new() # Sans cela, le menu suit la caméra.
	layer.layer = 5
	add_child(layer)
	var dim := ColorRect.new() # Sépare le menu du décor.
	dim.color = Color(0.1, 0.08, 0.07, 0.92)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	layer.add_child(_wardrobe)
	PauseManager.request_pause(REASON)


func _close_wardrobe() -> void:
	if is_instance_valid(_wardrobe):
		_wardrobe.get_parent().queue_free()
		_wardrobe = null
	Profile.apply_to(local_player.get_node_or_null("Visual") as Node2D)
	DiscordManager.set_shop()
	PauseManager.release_pause(REASON)


func _announce(text: String) -> void:
	message.text = text
	message.show()
	get_tree().create_timer(2.5, false).timeout.connect(message.hide)


func _create_status_hud() -> void:
	var hud := CanvasLayer.new()
	hud.layer = 10
	hud.follow_viewport_enabled = false
	add_child(hud)
	var panel := VBoxContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -320
	panel.offset_right = -20
	panel.offset_top = 20
	panel.offset_bottom = 110
	hud.add_child(panel)
	for key in [&"coins", &"ichor", &"wandering_mage", &"inquisitor"]:
		var label := Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(label)
		_status_labels[key] = label
	_update_status_hud()


func _update_status_hud() -> void:
	if _status_labels.is_empty():
		return
	_status_labels[&"coins"].text = "COINS: %d" % Profile.coins
	_status_labels[&"ichor"].text = "ICHOR: %d" % Profile.ichor
	_status_labels[&"wandering_mage"].text = "Wandering Mage: %d" % int(Profile.standing.get(&"wandering_mage", 0))
	_status_labels[&"inquisitor"].text = "Inquisitor: %d" % int(Profile.standing.get(&"inquisitor", 0))


func _setup_multiplayer_players() -> void:
	if multiplayer.multiplayer_peer == null or LANNetwork.peer_names.is_empty() or not LANNetwork.peer_names.has(multiplayer.get_unique_id()):
		local_player = get_node_or_null("PlayerChar") as CharacterBody2D
		if local_player == null:
			local_player = find_child("PlayerChar", true, false) as CharacterBody2D
		if local_player == null:
			push_warning("ShopWorld PlayerChar could not be resolved")
			return
		local_player.show()
		local_player.visible = true
		local_player.z_index = 5
		local_player.process_mode = Node.PROCESS_MODE_INHERIT
		local_player.set_physics_process(true)
		var visual := local_player.get_node_or_null("Visual") as Node2D
		if visual != null:
			visual.show()
			visual.visible = true
			var body := visual.get_node_or_null("CharSprite") as Sprite2D
			if body != null:
				body.show()
				body.visible = true
		return
	var existing := get_node_or_null("PlayerChar") as CharacterBody2D
	if existing != null:
		existing.queue_free()
		await existing.tree_exited
	var peers: Array[int] = []
	for peer_id in LANNetwork.peer_names:
		peers.append(int(peer_id))
	peers.sort()
	for i in peers.size():
		var peer_id := peers[i]
		var player := PlayerScene.instantiate() as CharacterBody2D
		player.name = "Player_%d" % peer_id
		player.position = Vector2(576 + i * 60, 470)
		player.set_multiplayer_authority(peer_id)
		player.process_mode = Node.PROCESS_MODE_INHERIT if peer_id == multiplayer.get_unique_id() else Node.PROCESS_MODE_DISABLED
		var prompt := Label.new()
		prompt.name = "Prompt"
		prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		player.add_child(prompt)
		var name_label := Label.new()
		name_label.name = "NameLabel"
		name_label.custom_minimum_size.x = 160
		name_label.size = Vector2(160, 30)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.text = Profile.player_name if peer_id == multiplayer.get_unique_id() else LANNetwork.get_peer_save(peer_id).get("player_name", "Player")
		name_label.top_level = true
		player.add_child(name_label)
		var sync_node := PlayerNetworkSync.new()
		sync_node.name = "NetworkSync"
		sync_node.set_multiplayer_authority(peer_id)
		player.add_child(sync_node)
		add_child(player)
		if peer_id == multiplayer.get_unique_id():
			local_player = player
		else:
			Profile.apply_save_to(player.get_node_or_null("Visual") as Node2D, LANNetwork.get_peer_save(peer_id))


func _update_name_labels() -> void:
	for player in get_children():
		if not player is CharacterBody2D or not player.name.begins_with("Player_"):
			continue
		var label := player.get_node_or_null("NameLabel") as Label
		if label != null:
			label.global_position = player.global_position + Vector2(0, -55) - label.size / 2.0
