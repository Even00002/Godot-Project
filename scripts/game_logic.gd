extends Node2D


@export var packed_enemy: PackedScene

@export var player_node: Node
@export var nav_node: Node


@export var waves: Array[Wave]

@export var current_wave: Array[Enemy]
@export var wave_id: int
@export var current_wave_idx: int = 0

@onready var spawner = $SpawnPath/Spawner


func _ready() -> void:
	current_wave_idx = 0
	load_wave()


func _process(_delta: float) -> void:
	spawner.progress_ratio += 1
	load_wave()


func load_wave():
	if not current_wave_idx >= (len(waves) + 1):
		if wave_id != waves[current_wave_idx].waveID:
			for enemies in waves[current_wave_idx].waveEnemies:
				for i in enemies.enemyAmount:
					current_wave.append(enemies.enemyType)
			wave_id = waves[current_wave_idx].waveID
			current_wave_idx += 1
	else:
		win()


func spawn_enemies():
	for listed_enemy in current_wave:
		var enemy = packed_enemy.instantiate()
		add_child(enemy)
		enemy.enemyRes = listed_enemy
		enemy.global_position = spawner.position


func win():
	pass
