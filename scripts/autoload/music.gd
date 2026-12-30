# Titre: Music
# Auteur: ClaudeAI + KayrosSteelhand (Louan Baconnier) + Copilot

## Choisit la musique selon la scène. Les trois pistes de vague jouent ensemble.
## Déposer dans res://assets/music/ : menu, game, boss, game_over (.ogg, .mp3 ou .wav).
extends Node

const FOLDER := "res://assets/music/"
const EXTENSIONS := ["ogg", "mp3", "wav"]
const BUS := &"Music"
const VOLUME_DB := -6.0 ## Marge pour ne pas saturer avec les bruitages.
const FADE := 0.8
const SLOT_RESOURCE := preload("res://resources/global/music_slots.tres")

var current: StringName = &""
var _players: Array[AudioStreamPlayer] = []
var _active: int = 0
var _tween: Tween
var _boss_stream: AudioStream
var _slot_players: Array[AudioStreamPlayer] = []
var _adaptive_tween: Tween
var _slot_index := {&"calm": 0, &"normal": 1, &"base": 1, &"intense": 2, &"shop": 3, &"location": 3, &"game_over": 4}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index(BUS) == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = BUS
		player.finished.connect(player.play) # Boucle.
		add_child(player)
		_players.append(player)
	for i in 5:
		var slot := AudioStreamPlayer.new()
		slot.bus = BUS
		slot.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(slot)
		_slot_players.append(slot)
	_set_default_slots()
	_start_adaptive_tracks()


func _process(_delta: float) -> void:
	var wanted := _wanted_track()
	if not Settings.music_enabled:
		_mute_adaptive()
		if current != &"":
			play(&"")
		return
	if current == &"":
		play(wanted)
		return
	if wanted != current:
		play(wanted)
	if current in [&"calm", &"normal", &"base", &"intense"]:
		_update_adaptive_volumes()


func _wanted_track() -> StringName:
	var scene := get_tree().current_scene
	if not Settings.music_enabled:
		return &""
	if scene == null:
		return current # Changement de scène en cours.
	var file := scene.scene_file_path.get_file()
	if file != "main.tscn":
		if file == "game_over.tscn":
			return &"game_over"
		if file == "shop_menu.tscn" or file == "achievements_menu.tscn":
			return &"shop"
		return &"menu"
	match scene.scene_file_path.get_file():
		"main.tscn":
			var boss := get_tree().get_first_node_in_group(&"Bosses")
			if boss != null:
				_boss_stream = boss.bossRes.bossMusic
				return &"boss"
			_boss_stream = null
			return &"normal"
		"game_over.tscn":
			return &"game_over"
		"shop_menu.tscn":
			return &"shop"
		"achievements_menu.tscn":
			return &"shop"
	return &"menu"


func play(track: StringName) -> void:
	if track == &"":
		_mute_adaptive()
		current = &""
		if _tween:
			_tween.kill()
		var old := _players[_active]
		_tween = create_tween().set_ignore_time_scale()
		_tween.tween_property(old, "volume_db", -60.0, FADE)
		_tween.tween_callback(old.stop).set_delay(FADE)
		return
	if track in [&"calm", &"normal", &"base", &"intense"]:
		if current not in [&"calm", &"normal", &"base", &"intense"]:
			if _tween:
				_tween.kill()
			var old := _players[_active]
			_tween = create_tween().set_ignore_time_scale()
			_tween.tween_property(old, "volume_db", -60.0, FADE)
			_tween.tween_callback(old.stop).set_delay(FADE)
		current = track
		_update_adaptive_volumes()
		return
	if _adaptive_tween:
		_adaptive_tween.kill()
	_adaptive_tween = create_tween().set_parallel().set_ignore_time_scale()
	for index in 3:
		_adaptive_tween.tween_property(_slot_players[index], "volume_db", -60.0, FADE)
	current = track
	if _tween:
		_tween.kill()
	var old := _players[_active]
	_active = 1 - _active
	var new := _players[_active]
	new.stop() # Jamais trois musiques à la fois.
	if track == &"boss" and _boss_stream != null:
		new.stream = _boss_stream
	elif track in _slot_index:
		new.stream = _slot_players[_slot_index[track]].stream
	else:
		new.stream = _find_stream(track)
	_tween = create_tween().set_parallel().set_ignore_time_scale()
	_tween.tween_property(old, "volume_db", -60.0, FADE)
	_tween.tween_callback(old.stop).set_delay(FADE)
	if new.stream != null:
		new.volume_db = -60.0
		new.play()
		_tween.tween_property(new, "volume_db", VOLUME_DB, FADE)


func set_slot(slot: StringName, stream: AudioStream) -> void:
	if slot == &"location":
		slot = &"shop"
	if slot == &"base":
		slot = &"normal"
	if slot not in _slot_index:
		push_warning("Unknown music slot: %s" % slot)
		return
	_slot_players[_slot_index[slot]].stream = stream
	SLOT_RESOURCE.set(String(slot), stream)
	ResourceSaver.save(SLOT_RESOURCE)
	if current == slot:
		play(slot)


func play_slot(slot: StringName) -> void:
	play(slot)


func _find_stream(track: StringName) -> AudioStream:
	if track == &"":
		return null
	for extension in EXTENSIONS:
		var path := "%s%s.%s" % [FOLDER, track, extension]
		if ResourceLoader.exists(path):
			return load(path)
	return null


func _set_default_slots() -> void:
	_slot_players[0].stream = SLOT_RESOURCE.calm if SLOT_RESOURCE.calm != null else _find_stream(&"calm") if _find_stream(&"calm") != null else _find_stream(&"game")
	_slot_players[1].stream = SLOT_RESOURCE.normal if SLOT_RESOURCE.normal != null else _find_stream(&"game")
	_slot_players[2].stream = SLOT_RESOURCE.intense if SLOT_RESOURCE.intense != null else _find_stream(&"boss") if _find_stream(&"boss") != null else _find_stream(&"game")
	_slot_players[3].stream = SLOT_RESOURCE.shop if SLOT_RESOURCE.shop != null else _find_stream(&"shop") if _find_stream(&"shop") != null else _find_stream(&"menu")
	_slot_players[4].stream = SLOT_RESOURCE.game_over if SLOT_RESOURCE.game_over != null else _find_stream(&"game_over") if _find_stream(&"game_over") != null else _find_stream(&"menu")


func _start_adaptive_tracks() -> void:
	for index in 3:
		var player := _slot_players[index]
		if player.stream != null:
			player.volume_db = -60.0
			player.play()
			player.finished.connect(player.play)


func _update_adaptive_volumes() -> void:
	if not Settings.music_enabled or get_tree().current_scene == null or get_tree().current_scene.scene_file_path.get_file() != "main.tscn":
		_mute_adaptive()
		return
	var visible := _visible_enemy_count()
	var normal_weight := clampf((float(visible) - 1.0) / maxf(1.0, float(SLOT_RESOURCE.intenseEnemyThreshold - 1) * SLOT_RESOURCE.normalBlendRange), 0.0, 1.0)
	var intense_weight := clampf((float(visible) - float(SLOT_RESOURCE.intenseEnemyThreshold)) / maxf(1.0, float(SLOT_RESOURCE.intenseEnemyThreshold)), 0.0, 1.0)
	var calm_weight := 1.0 - normal_weight
	var normal_volume := normal_weight * (1.0 - intense_weight)
	var intense_volume := intense_weight
	var calm_volume := calm_weight
	if visible >= SLOT_RESOURCE.intenseEnemyThreshold:
		calm_volume = 0.0
		normal_volume = 1.0 - intense_weight
		intense_volume = intense_weight
	if _adaptive_tween:
		_adaptive_tween.kill()
	_adaptive_tween = create_tween().set_parallel().set_ignore_time_scale()
	_adaptive_tween.tween_property(_slot_players[0], "volume_db", _db(calm_volume), FADE)
	_adaptive_tween.tween_property(_slot_players[1], "volume_db", _db(normal_volume), FADE)
	_adaptive_tween.tween_property(_slot_players[2], "volume_db", _db(intense_volume), FADE)


func _db(linear: float) -> float:
	return -60.0 if linear <= 0.001 else VOLUME_DB + linear_to_db(linear)


func _mute_adaptive() -> void:
	if _adaptive_tween:
		_adaptive_tween.kill()
	_adaptive_tween = create_tween().set_parallel().set_ignore_time_scale()
	for index in 3:
		_adaptive_tween.tween_property(_slot_players[index], "volume_db", -60.0, FADE)


func _visible_enemy_count() -> int:
	var player := get_tree().get_first_node_in_group(&"Player")
	if player == null:
		return 0
	var camera: Camera2D = player.get_node_or_null("PlayerCam") as Camera2D
	if camera == null:
		return 0
	var viewport := get_viewport()
	var size := viewport.get_visible_rect().size / camera.zoom
	var rect := Rect2(camera.get_screen_center_position() - size * 0.5, size)
	var count := 0
	for enemy in get_tree().get_nodes_in_group(&"Enemies"):
		if is_instance_valid(enemy) and rect.has_point(enemy.global_position):
			count += 1
	return count
