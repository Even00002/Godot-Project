extends Node2D


@export var packed_enemy: PackedScene

@export var player_node: Node
@export var nav_node: Node


@export var waves: Array[Wave]

@export var current_wave: Array[Enemy]
@export var wave_id: int
@export var current_wave_idx: int = 0

@onready var spawner = $SpawnPath/Spawner
@onready var enemy_manager = $Enemies
@onready var wave_delay = $WaveDelay


var wave_on_cooldown: bool = true


func _ready() -> void:
	current_wave_idx = 0
	load_wave()
	wave_delay.start()


func _process(_delta: float) -> void:
	spawner.progress_ratio += 1
	load_wave()
	
	
	if wave_on_cooldown:
		if len(enemy_manager.get_children()) == 0:
			wave_delay.start()
	else:
		spawn_enemies()


func load_wave():
	if not current_wave_idx >= (len(waves) + 1):
		if wave_id != waves[current_wave_idx].waveID:
			for mob in waves[current_wave_idx].waveEnemies:
				for i in mob.enemyAmount:
					current_wave.append(mob.enemyType)
			wave_id = waves[current_wave_idx].waveID
			current_wave_idx += 1
	else:
		win()


func spawn_enemies():
	print(current_wave)
	for listed_enemy in current_wave:
		var enemy = packed_enemy.instantiate()
		enemy_manager.add_child(enemy)
		enemy.enemyRes = listed_enemy
		enemy.global_position = spawner.position
		await get_tree().create_timer(randf_range(.75, 2)).timeout


func win():
	print("WON!")


func _on_wave_delay_timeout() -> void:
	print("WAVE TIMER FINISHED")
	wave_on_cooldown = false
	spawn_enemies()
