extends Node2D

const MAX_WAVE_SIZE := 200
const BOSS_HEALTH := 8.0
const BOSS_DAMAGE := 2.0
const BOSS_XP := 8.0
const BOSS_SCALE := 1.8

@export var packed_enemy: PackedScene
@export var packed_boss: PackedScene
@export var player_node: Node
@export var nav_node: Node

@export var level_scene: PackedScene ## Utilisé si main.tscn est lancée directement.

@export var gamemode: GameMode
@export var waves: Array[Wave] ## Utilisé si aucun mode n'est choisi.
@export var current_wave: Array[Enemy]
@export var wave_id: int
@export var current_wave_idx: int = 0

@onready var enemy_manager = $Enemies
@onready var level_manager = $Level
@onready var wave_delay = $WaveDelay
@onready var event_sound = $GameSound

var spawner

var wave_on_cooldown: bool = true
var is_spawning: bool = false

var _tier_points: int = 0
var _banner := preload("res://scripts/ui/wave_banner.gd").new()

func _ready() -> void:
	add_child(_banner)
	apply_session()
	build_level()
	if Settings.touch_controls:
		var touch := preload("res://scripts/ui/touch_controls.gd").new()
		touch.player = player_node
		touch.pause_menu = $PauseMenu
		$UI.add_child(touch)
	current_wave_idx = 0
	if load_wave():
		wave_delay.start()

func _process(_delta: float) -> void:
	print(enemy_manager.get_children())
	spawner.progress += 10
	
	if not wave_on_cooldown and not is_spawning and _alive_count() == 0:
		wave_on_cooldown = true
		_slow_motion()
		_banner.announce("WAVE %d CLEARED" % current_wave_idx)
		if load_wave():
			wave_delay.start()


## Les chiffres de dégâts sont aussi enfants de "Enemies" : on ne compte que les ennemis.
func _alive_count() -> int:
	return enemy_manager.get_children().filter(func(n): return n.is_in_group("Enemies") and not n.is_queued_for_deletion()).size()


func _slow_motion() -> void:
	Engine.time_scale = 0.3
	get_tree().create_timer(0.6, true, false, true).timeout.connect(Engine.set_time_scale.bind(1.0))


func apply_session() -> void:
	if GameSession.level:
		level_scene = GameSession.level
	if GameSession.mode:
		gamemode = GameSession.mode
	if gamemode == null:
		gamemode = GameMode.new() # Valeurs neutres.
		gamemode.waves = waves
	
	wave_delay.wait_time = gamemode.waveWait
	
	player_node.max_health *= gamemode.playerHealthMultiplier
	player_node.current_health = player_node.max_health
	player_node.mana_regen *= gamemode.playerManaRegenMultiplier
	player_node.upgrade_choice_count = gamemode.upgradeChoices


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
					type = gamemode.enemyPool.pick_random()
				if type != null:
					current_wave.append(_make_enemy(type, number))
		wave_id = wave_data.waveID
	
	if _is_boss_wave(number):
		event_sound.stream = preload("res://assets/sound/boss-wave.mp3")
		event_sound.play()
		_add_boss(number)
	
	current_wave_idx = number
	return true


func _build_endless_wave(number: int) -> void:
	var pool := gamemode.endless_enemyPool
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
			var picked: Enemy = affordable.pick_random()
			budget -= maxi(picked.enemyTier, 1)
			current_wave.append(_make_enemy(picked, number))
	else:
		var amount := gamemode.endless_baseAmount * pow(1.0 + gamemode.endless_enemyIncrease, number - 1)
		for i in mini(roundi(amount * gamemode.enemyAmountMultiplier), MAX_WAVE_SIZE):
			current_wave.append(_make_enemy(pool.pick_random(), number))


## Copie l'ennemi pour appliquer la difficulté sans modifier le fichier .tres.
func _make_enemy(source: Enemy, number: int) -> Enemy:
	var res: Enemy = source.duplicate()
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


func _add_boss(number: int) -> void:
	var pool := gamemode.endless_bossPool
	if not gamemode.endless_enable and not gamemode.bossPool.is_empty():
		pool = gamemode.bossPool
	#if pool.is_empty():
	#	pool = gamemode.endless_enemyPool
	#if pool.is_empty():
	#	return
	#var boss := _make_enemy(pool.pick_random(), number)
	if pool.is_empty():
		return
	var boss := _make_enemy(pool.pick_random(), number)
	#if gamemode.endless_bossPool.is_empty():
	#	boss.enemyHealth = roundi(boss.enemyHealth * BOSS_HEALTH)
	#	boss.enemyAttack.meleeDamage = roundi(boss.enemyAttack.meleeDamage * BOSS_DAMAGE)
	#	boss.enemyXp = roundi(boss.enemyXp * BOSS_XP)
	boss.set_meta(&"is_boss", true)
	current_wave.append(boss)


func build_level():
	var level = level_scene.instantiate()
	level_manager.add_child(level)
	spawner = level.get_node("SpawnPath/Spawner")


func spawn_enemies() -> void:
	is_spawning = true
	print("Spawning wave: ", current_wave_idx, " (", current_wave.size(), " enemies)")
	
	for listed_enemy in current_wave:
		if not listed_enemy.has_meta(&"is_boss"):
			var enemy = packed_enemy.instantiate()
			enemy.enemyRes = listed_enemy
			enemy_manager.add_child(enemy)
			enemy.player = player_node
			enemy.global_position = spawner.global_position
		#	enemy.get_node("Visual").scale *= BOSS_SCALE
		else:
			var boss = packed_boss.instantiate()
			boss.bossRes = listed_enemy
			enemy_manager.add_child(boss)
			boss.player = player_node
			boss.global_position = spawner.global_position
		var delay := randf_range(0.75, 2.0) * gamemode.spawnIntervalMultiplier
		await get_tree().create_timer(delay, false).timeout # false : respecte la pause.
		
	is_spawning = false

func win() -> void:
	set_process(false)
	if current_wave_idx == 0: # Aucune vague configurée.
		return
	Profile.reward(current_wave_idx)
	_banner.announce.call_deferred("VICTORY!  +%d coins" % Profile.last_reward)
	await get_tree().create_timer(3.0, false).timeout
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

func _on_wave_delay_timeout() -> void:
	print("WAVE TIMER FINISHED")
	wave_on_cooldown = false
	_banner.announce("WAVE %d" % current_wave_idx)
	spawn_enemies()
