# Titre: Music
# Auteur: ClaudeAI

## Choisit la musique selon la scène. Deux lecteurs au maximum (fondu enchaîné).
## Déposer dans res://assets/music/ : menu, game, boss, game_over (.ogg, .mp3 ou .wav).
extends Node

const FOLDER := "res://assets/music/"
const EXTENSIONS := ["ogg", "mp3", "wav"]
const BUS := &"Music"
const VOLUME_DB := -6.0 ## Marge pour ne pas saturer avec les bruitages.
const FADE := 0.8

var current: StringName = &""
var _players: Array[AudioStreamPlayer] = []
var _active: int = 0
var _tween: Tween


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
			return &"boss" if get_tree().get_first_node_in_group(&"Bosses") else &"game"
		"game_over.tscn":
			return &"game_over"
	return &"menu"


func play(track: StringName) -> void:
	current = track
	if _tween:
		_tween.kill()
	var old := _players[_active]
	_active = 1 - _active
	var new := _players[_active]
	new.stop() # Jamais trois musiques à la fois.
	new.stream = _find_stream(track)
	_tween = create_tween().set_parallel().set_ignore_time_scale()
	_tween.tween_property(old, "volume_db", -60.0, FADE)
	_tween.tween_callback(old.stop).set_delay(FADE)
	if new.stream != null:
		new.volume_db = -60.0
		new.play()
		_tween.tween_property(new, "volume_db", VOLUME_DB, FADE)


func _find_stream(track: StringName) -> AudioStream:
	if track == &"":
		return null
	for extension in EXTENSIONS:
		var path := "%s%s.%s" % [FOLDER, track, extension]
		if ResourceLoader.exists(path):
			return load(path)
	return null
