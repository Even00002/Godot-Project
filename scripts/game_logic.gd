extends Node2D

@export var packed_enemy: PackedScene
@export var player_node: Node
@export var nav_node: Node

@export var level_scene: PackedScene

@export var gamemode: GameMode
@export var waves: Array[Wave]
@export var current_wave: Array[Enemy]
@export var wave_id: int
@export var current_wave_idx: int = 0

@onready var enemy_manager = $Enemies
@onready var level_manager = $Level
@onready var wave_delay = $WaveDelay

var spawner

var wave_on_cooldown: bool = true
var is_spawning: bool = false

func _ready() -> void:
	build_level()
	current_wave_idx = 0
	load_wave()
	wave_delay.start()

func _process(_delta: float) -> void:
	spawner.progress += 10
	
	if not wave_on_cooldown and not is_spawning and enemy_manager.get_child_count() == 0:
		wave_on_cooldown = true
		load_wave()
		if current_wave.size() > 0:
			wave_delay.start()

func load_wave() -> void:
	current_wave.clear()
	
	if current_wave_idx < waves.size():
		var wave_data = waves[current_wave_idx]
		for mob in wave_data.waveEnemies:
			for i in mob.enemyAmount:
				current_wave.append(mob.enemyType)
		wave_id = wave_data.waveID
		current_wave_idx += 1
	else:
		win()


func build_level():
	var level = level_scene.instantiate()
	level_manager.add_child(level)
	spawner = $Level/Level/SpawnPath/Spawner


func spawn_enemies() -> void:
	is_spawning = true
	print("Spawning wave: ", current_wave)
	
	for listed_enemy in current_wave:
		var enemy = packed_enemy.instantiate()
		enemy.enemyRes = listed_enemy
		enemy_manager.add_child(enemy)
		enemy.player = player_node
		enemy.global_position = spawner.global_position
		await get_tree().create_timer(randf_range(0.75, 2.0)).timeout
		
	is_spawning = false

func win() -> void:
	print("WON!")
	set_process(false)

func _on_wave_delay_timeout() -> void:
	print("WAVE TIMER FINISHED")
	wave_on_cooldown = false
	spawn_enemies()
