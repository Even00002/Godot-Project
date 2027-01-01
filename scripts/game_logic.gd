extends Node2D

const MAX_WAVE_SIZE := 200
const BOSS_HEALTH := 8.0
const BOSS_DAMAGE := 2.0
const BOSS_XP := 8.0
const BOSS_SCALE := 1.8

@export var packed_enemy: PackedScene
@export var packed_boss: PackedScene
@export var player_node: Node
const PlayerScene := preload("res://scenes/player/player_char.tscn")
const PlayerNetworkSync := preload("res://scripts/player/player_network_sync.gd")
const EnemyNetworkSync := preload("res://scripts/enemies/enemy_network_sync.gd")
const UpgradePool := preload("res://resources/global/upgrade_pool.tres")
const GameOverScene := preload("res://scenes/ui/game_over.tscn")
@export var nav_node: Node

@export var level_scene: PackedScene ## Utilisé si main.tscn est lancée directement.

@export var gamemode: GameMode
@export var waves: Array[Wave] ## Utilisé si aucun mode n'est choisi.
@export var current_wave: Array[Enemy]
@export var wave_id: int
@export var current_wave_idx: int = 0
@export_range(0.0, 1.0, 0.01) var trader_wave_chance: float = 0.18
@export var trader_min_wave: int = 2

@export_group("Event Sounds")
@export var waveBossSound: AudioStream
@export var waveNewSound: AudioStream
@export var waveTraderSound: AudioStream

@onready var enemy_manager = $Enemies
@onready var level_manager = $Level
@onready var wave_delay = $WaveDelay
@onready var event_sound = $GameSound
@onready var day_night = $DayNight

var spawner
var _trader_pending: bool = false
var _dead_peers: Dictionary = {}

var wave_on_cooldown: bool = true
var is_spawning: bool = false

var _tier_points: int = 0
var _banner := preload("res://scenes/ui/wave_banner.tscn").instantiate()

func _ready() -> void:
	add_child(_banner)
	apply_session()
	await _setup_multiplayer_players()
	build_level()
	if Settings.touch_controls:
		var touch := preload("res://scripts/ui/touch_controls.gd").new()
		touch.player = player_node
		touch.pause_menu = $PauseMenu
		$UI.add_child(touch)
	current_wave_idx = 0
	if multiplayer.multiplayer_peer == null and load_wave():
		wave_delay.start()
	elif multiplayer.multiplayer_peer != null and multiplayer.get_unique_id() == 1 and load_wave():
		wave_delay.start()

func _process(_delta: float) -> void:
	_update_name_labels()
	_update_day_night()
	if multiplayer.multiplayer_peer != null and multiplayer.get_unique_id() != 1:
		return
	spawner.progress += randi_range(5,25)
	
	if not wave_on_cooldown and not is_spawning and _alive_count() == 0:
		wave_on_cooldown = true
		_slow_motion()
		_banner.announce("WAVE %d CLEARED" % current_wave_idx)
		Achievements.increment_stat(&"waves_cleared")
		_respawn_dead_players()
		if not _trader_pending and _should_spawn_trader():
			_spawn_trader()
			return
		if load_wave():
			wave_delay.start()


## Les chiffres de dégâts sont aussi enfants de "Enemies" : on ne compte que les ennemis.
func _alive_count() -> int:
	return enemy_manager.get_children().filter(func(n): return n.is_in_group("Enemies") and not n.is_queued_for_deletion()).size()


@rpc("any_peer", "call_remote", "reliable")
func _report_player_dead(peer_id: int) -> void:
	if multiplayer.get_unique_id() != 1:
		return
	_dead_peers[peer_id] = true
	_check_all_dead()


func _check_all_dead() -> void:
	if multiplayer.multiplayer_peer == null or multiplayer.get_unique_id() != 1:
		return
	for peer_id in LANNetwork.peer_names:
		if not _dead_peers.has(int(peer_id)):
			return
	_all_players_dead.rpc(current_wave_idx - 1)


@rpc("authority", "call_local", "reliable")
func _all_players_dead(waves_survived: int) -> void:
	Profile.reward(waves_survived)
	Achievements.increment_stat(&"coins_earned", Profile.last_reward)
	get_tree().change_scene_to_packed(GameOverScene)


func _respawn_dead_players() -> void:
	if multiplayer.multiplayer_peer == null or multiplayer.get_unique_id() != 1:
		return
	var peers: Array[int] = []
	for peer_id in LANNetwork.peer_names:
		peers.append(int(peer_id))
	peers.sort()
	for i in peers.size():
		var peer_id := peers[i]
		if not _dead_peers.has(peer_id):
			continue
		var position := Vector2(393 + i * 60, 291)
		var player := get_node_or_null("Player_%d" % peer_id)
		if peer_id == 1:
			player.respawn(position)
		else:
			player._respawn_player.rpc_id(peer_id, position)
		_dead_peers.erase(peer_id)


func _slow_motion() -> void:
	Engine.time_scale = 0.3
	get_tree().create_timer(0.6, true, false, true).timeout.connect(Engine.set_time_scale.bind(1.0))


func apply_session() -> void:
	if GameSession.level:
		level_scene = GameSession.level
	if GameSession.mode:
		gamemode = GameSession.mode
	if gamemode == null:
		gamemode = GameMode.new()
		gamemode.waves = waves
	wave_delay.wait_time = gamemode.waveWait
	_apply_mode_to_player(player_node)


func _apply_mode_to_player(player: Node) -> void:
	player.max_health *= gamemode.playerHealthMultiplier
	player.current_health = player.max_health
	player.mana_regen *= gamemode.playerManaRegenMultiplier
	player.upgrade_choice_count = gamemode.upgradeChoices


func _setup_multiplayer_players() -> void:
	if multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer is OfflineMultiplayerPeer or LANNetwork.peer_names.is_empty():
		return
	var existing := get_node_or_null("PlayerChar")
	if existing != null:
		player_node = null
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
		player.position = Vector2(393 + i * 60, 291)
		player.upgrade_pool = UpgradePool
		player.set_multiplayer_authority(peer_id)
		player.process_mode = Node.PROCESS_MODE_INHERIT if peer_id == multiplayer.get_unique_id() else Node.PROCESS_MODE_DISABLED
		var sync_node := PlayerNetworkSync.new()
		sync_node.name = "NetworkSync"
		sync_node.set_multiplayer_authority(peer_id)
		player.add_child(sync_node)
		var name_label := Label.new()
		name_label.name = "NameLabel"
		name_label.custom_minimum_size.x = 160
		name_label.size = Vector2(160, 30)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.text = Profile.player_name if peer_id == multiplayer.get_unique_id() else LANNetwork.get_peer_save(peer_id).get("player_name", "Player")
		name_label.top_level = true
		player.add_child(name_label)
		add_child(player)
		_apply_mode_to_player(player)
		if peer_id == multiplayer.get_unique_id():
			player_node = player
			$UpgradeMenu.upgrade_chosen.connect(player._on_upgrade_chosen)


func _update_name_labels() -> void:
	for player in get_children():
		if not player is CharacterBody2D or not player.name.begins_with("Player_"):
			continue
		var label := player.get_node_or_null("NameLabel") as Label
		if label != null:
			label.global_position = player.global_position + Vector2(0, -55) - label.size / 2.0


## Prépare la vague suivante. Renvoie false s'il n'y en a plus.
func load_wave() -> bool:
	current_wave.clear()
	
	var number := current_wave_idx + 1
	var last := gamemode.winWave# if gamemode.endless_enable else gamemode.waves.size()
	if (last >= 0 and number > last) or (not gamemode.endless_enable and number > gamemode.waves.size()):
		win()
		return false
	
	if gamemode.endless_enable:
		_build_endless_wave(number)
		wave_id = number
	else:
		var wave_data := gamemode.waves[current_wave_idx]
		for mob in wave_data.waveEnemies:
			for i in roundi(mob.enemyAmount * gamemode.enemyAmountMultiplier):
				var type: Enemy = mob.enemyType
				if (gamemode.randomFromPool or type == null) and not gamemode.enemyPool.is_empty():
					type = _weighted_pick(gamemode.enemyPool)
				if type != null and _enemy_available(type):
					current_wave.append(_make_enemy(type, number))
		wave_id = wave_data.waveID
	
	var boss_wave := _is_boss_wave(number)
	if boss_wave:
		event_sound.stream = waveBossSound
		event_sound.play()
		_add_boss(number)
	if not boss_wave:
		event_sound.stream = waveNewSound
		_add_sub_bosses(number)
	
	current_wave_idx = number
	if boss_wave and not current_wave.is_empty():
		DiscordManager.set_boss(current_wave[0].enemyName)
	else:
		DiscordManager.set_fighting(current_wave_idx)
	QuestManager.record_custom(&"enemyAmountMultiplier", gamemode.enemyAmountMultiplier)
	QuestManager.record_wave_survived(number)
	_sync_wave_state.rpc(current_wave_idx)
	return true


func _update_day_night() -> void:
	var wave := current_wave_idx
	var phase := &"night"
	var color := Color(0.12, 0.16, 0.28)
	if wave <= 1:
		phase = &"morning"
		color = Color(1.0, 0.9, 0.75)
	elif wave <= 4:
		phase = &"day"
		color = Color.WHITE
	elif wave <= 5:
		phase = &"evening"
		color = Color(0.7, 0.55, 0.45)
	elif wave == 6:
		phase = &"night"
	else:
		var cycle := (wave - 7) % 5
		if cycle <= 2:
			phase = &"day"
			color = Color.WHITE
		elif cycle == 3:
			phase = &"evening"
			color = Color(0.7, 0.55, 0.45)
		else:
			phase = &"night"
	day_night.color = color
	var lantern := player_node.get_node_or_null("Lantern") as PointLight2D
	if lantern != null:
		lantern.enabled = phase == &"night"


func _build_endless_wave(number: int) -> void:
	var pool := gamemode.endless_enemyPool.filter(func(e: Enemy): return _enemy_available(e))
	if pool.is_empty():
		push_error("endless_enemyPool est vide.")
		return
	
	if gamemode.endless_useTierInstead:
		# Le budget grandit à chaque vague. Un ennemi coûte son tier.
		var low := mini(gamemode.endless_tierIncreaseMin, gamemode.endless_tierIncreaseMax)
		var high := maxi(gamemode.endless_tierIncreaseMin, gamemode.endless_tierIncreaseMax)
		_tier_points += randi_range(low, high)
		var budget := roundi((gamemode.endless_baseAmount + _tier_points) * gamemode.enemyAmountMultiplier)
		while budget > 0 and current_wave.size() < MAX_WAVE_SIZE:
			var affordable := pool.filter(func(e: Enemy): return maxi(e.enemyTier, 1) <= budget)
			if affordable.is_empty():
				break
			var picked: Enemy = _weighted_pick(affordable)
			budget -= maxi(picked.enemyTier, 1)
			current_wave.append(_make_enemy(picked, number))
	else:
		var amount := gamemode.endless_baseAmount * pow(1.0 + gamemode.endless_enemyIncrease, number - 1)
		for i in mini(roundi(amount * gamemode.enemyAmountMultiplier), MAX_WAVE_SIZE):
			current_wave.append(_make_enemy(_weighted_pick(pool), number))


## Copie l'ennemi pour appliquer la difficulté sans modifier le fichier .tres.
func _make_enemy(source: Enemy, number: int) -> Enemy:
	var res: Enemy = source.duplicate()
	res.set_meta(&"source_path", source.resource_path)
	var health := res.enemyHealth * gamemode.enemyHealthMultiplier
	if gamemode.endless_enable:
		health *= 1.0 + gamemode.endless_healthIncrease * (number - 1)
	res.enemyHealth = maxi(1, roundi(health))
	res.enemySpeed = roundi(res.enemySpeed * gamemode.enemySpeedMultiplier)
	res.enemyXp = roundi(res.enemyXp * gamemode.xpMultiplier)
	res.enemyAttack = res.enemyAttack.duplicate()
	res.enemyAttack.meleeDamage = roundi(res.enemyAttack.meleeDamage * gamemode.enemyDamageMultiplier)
	if res is Boss:
		var pattern: Array[EnemyAttack] = []
		for attack in res.bossPattern:
			var copy: EnemyAttack = attack.duplicate()
			copy.meleeDamage = roundi(copy.meleeDamage * gamemode.enemyDamageMultiplier)
			copy.damageMultiplier = gamemode.enemyDamageMultiplier
			pattern.append(copy)
		res.bossPattern = pattern
	return res


func _is_boss_wave(number: int) -> bool:
	if gamemode.endless_enable:
		return gamemode.endless_bossWaves > 0 and number % gamemode.endless_bossWaves == 0
	return number in gamemode.bossWaves


func _add_boss(number: int) -> bool:
	var pool := gamemode.endless_bossPool
	if not gamemode.endless_enable and not gamemode.bossPool.is_empty():
		pool = gamemode.bossPool
	#if pool.is_empty():
	#	pool = gamemode.endless_enemyPool
	#if pool.is_empty():
	#	return
	#var boss := _make_enemy(_weighted_pick(pool), number)
	if pool.is_empty():
		return false
	var source: Enemy = _weighted_pick(pool)
	if source == null:
		return false
	var boss := _make_enemy(source, number)
	#if gamemode.endless_bossPool.is_empty():
	#	boss.enemyHealth = roundi(boss.enemyHealth * BOSS_HEALTH)
	#	boss.enemyAttack.meleeDamage = roundi(boss.enemyAttack.meleeDamage * BOSS_DAMAGE)
	#	boss.enemyXp = roundi(boss.enemyXp * BOSS_XP)
	boss.set_meta(&"is_boss", true)
	current_wave.clear()
	current_wave.append(boss)
	return true


## Sous-boss : mêlés aux ennemis de la vague, pas à chaque vague.
func _add_sub_bosses(number: int) -> void:
	if number < gamemode.miniBossMinWave or gamemode.miniBossPool.is_empty():
		return
	for i in gamemode.miniBossMax:
		if randf() >= gamemode.miniBossChance:
			break
		var source: Enemy = _weighted_pick(gamemode.miniBossPool)
		if source == null:
			continue
		if not source is Boss:
			continue
		var sub_boss := _make_enemy(source, number)
		sub_boss.set_meta(&"is_boss", true) # Utilise la scène des boss.
		current_wave.insert(randi_range(0, current_wave.size()), sub_boss)


func build_level():
	var level = level_scene.instantiate()
	level_manager.add_child(level)
	spawner = level.get_node("SpawnPath/Spawner")


func spawn_enemies() -> void:
	is_spawning = true
	print("Spawning wave: ", current_wave_idx, " (", current_wave.size(), " enemies)")
	
	for listed_enemy in current_wave:
		var source_path := String(listed_enemy.get_meta(&"source_path", listed_enemy.resource_path))
		if not listed_enemy.has_meta(&"is_boss"):
			_spawn_enemy_rpc.rpc(source_path, current_wave_idx, false, spawner.global_position)
		#	enemy.get_node("Visual").scale *= BOSS_SCALE
		else:
			_spawn_enemy_rpc.rpc(source_path, current_wave_idx, true, spawner.global_position)
		var delay := randf_range(0.75, 2.0) * gamemode.spawnIntervalMultiplier
		await get_tree().create_timer(delay, false).timeout # false : respecte la pause.
		
	is_spawning = false


@rpc("authority", "call_local", "reliable")
func _spawn_enemy_rpc(source_path: String, number: int, is_boss: bool, position: Vector2) -> void:
	var source := load(source_path) as Enemy
	if source == null:
		push_error("Cannot spawn multiplayer enemy: %s" % source_path)
		return
	var listed_enemy := _make_enemy(source, number)
	var enemy := (packed_boss if is_boss else packed_enemy).instantiate()
	if is_boss:
		enemy.bossRes = listed_enemy
	else:
		enemy.enemyRes = listed_enemy
	enemy.player = player_node
	enemy.global_position = position
	enemy.set_multiplayer_authority(1)
	enemy.process_mode = Node.PROCESS_MODE_INHERIT if multiplayer.get_unique_id() == 1 else Node.PROCESS_MODE_DISABLED
	var sync_node := EnemyNetworkSync.new()
	sync_node.name = "NetworkSync"
	sync_node.set_multiplayer_authority(1)
	enemy.add_child(sync_node)
	enemy_manager.add_child(enemy)


@rpc("authority", "call_local", "reliable")
func _sync_wave_state(index: int) -> void:
	current_wave_idx = index

func win() -> void:
	set_process(false)
	if current_wave_idx == 0: # Aucune vague configurée.
		return
	Profile.reward(current_wave_idx)
	Achievements.increment_stat(&"coins_earned", Profile.last_reward)
	Achievements.increment_stat(&"victories")
	_banner.announce.call_deferred("VICTORY!  +%d coins" % Profile.last_reward)
	await get_tree().create_timer(3.0, false).timeout
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _on_wave_delay_timeout() -> void:
	print("WAVE TIMER FINISHED")
	wave_on_cooldown = false
	_banner.announce("WAVE %d" % current_wave_idx)
	spawn_enemies()


func _weighted_pick(items: Array) -> Variant:
	var total := 0.0
	var available := items.filter(func(item): return not item is Enemy or _enemy_available(item))
	for item in available:
		var weight := float(item.get("spawnWeight")) if item.get("spawnWeight") != null else 1.0
		total += maxf(0.0, weight)
	if total <= 0.0:
		return available.pick_random() if not available.is_empty() else null
	var roll := randf() * total
	for item in available:
		roll -= maxf(0.0, float(item.get("spawnWeight")) if item.get("spawnWeight") != null else 1.0)
		if roll <= 0.0:
			return item
	return available.back()


func _enemy_available(enemy: Enemy) -> bool:
	return enemy == null or enemy.event_id.is_empty() or SystemDate.is_event_active(enemy.event_id)


func _should_spawn_trader() -> bool:
	return current_wave_idx >= trader_min_wave and randf() < trader_wave_chance


func _spawn_trader() -> void:
	event_sound.stream = waveTraderSound
	event_sound.play()
	_trader_pending = true
	var trader = preload("res://scenes/npc/trader.tscn").instantiate()
	trader.player = player_node
	trader.game_logic = self
	trader.global_position = level_manager.get_child(0).global_position + Vector2(1024, 512)
	add_child(trader)
	trader.finished.connect(_on_trader_finished)


func _on_trader_finished() -> void:
	_trader_pending = false
	if load_wave():
		wave_delay.start()
