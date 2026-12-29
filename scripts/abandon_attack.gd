# Titre: Attaque d'abandon
# Auteur: ClaudeAI

extends Node2D

const SPECIAL_BOSS := preload("res://resources/enemies/bosses/special_abandon_boss.tres")
const BOSS_SCENE := preload("res://scenes/enemies/boss.tscn")

var player: Node2D

@onready var warning: ColorRect = $Warning
@onready var timer: Timer = $Timer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	global_position = player.global_position
	warning.position = Vector2(-320, -320)
	warning.size = Vector2(640, 640)
	timer.timeout.connect(_resolve)
	timer.start()


func _resolve() -> void:
	if is_instance_valid(player) and player.is_parrying:
		_spawn_special_boss()
	elif is_instance_valid(player):
		player.current_health = 0
		player.check_health()
	queue_free()


func _spawn_special_boss() -> void:
	var boss = BOSS_SCENE.instantiate()
	boss.bossRes = SPECIAL_BOSS
	boss.player = player
	boss.global_position = player.global_position + Vector2(420, 0)
	get_parent().add_child(boss)
