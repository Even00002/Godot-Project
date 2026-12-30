# Titre: Music
# Auteur: ClaudeAI + KayrosSteelhand (Louan Baconnier) + Copilot

## Choisit la musique selon la scène. Deux lecteurs au maximum (fondu enchaîné).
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


func _process(_delta: float) -> void:
	var wanted := _wanted_track()
	if wanted != current:
		play(wanted)


func _wanted_track() -> StringName:
	var scene := get_tree().current_scene
	if not Settings.music_enabled:
		return &""
	if scene == null:
		return current # Changement de scène en cours.
	match scene.scene_file_path.get_file():
		"main.tscn":
			var boss := get_tree().get_first_node_in_group(&"Bosses")
			if boss != null:
				_boss_stream = boss.bossRes.bossMusic
				return &"boss"
			_boss_stream = null
			var main := scene
			if bool(main.get("wave_on_cooldown")) or (bool(main.get("is_spawning")) and get_tree().get_nodes_in_group("Enemies").is_empty()):
				return &"calm"
			if get_tree().get_nodes_in_group("Enemies").size() >= 8:
				return &"intense"
			return &"base"
		"game_over.tscn":
			return &"game_over"
		"shop_menu.tscn":
			return &"shop"
	return &"menu"


func play(track: StringName) -> void:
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
