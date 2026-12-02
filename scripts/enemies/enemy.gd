# Titre: Enemy
# Auteur: Kayros Steelhand (Louan Baconnier)

extends CharacterBody2D

@onready var sprite = $Visual/Sprite
@onready var attackZone = $AttackZone


@export var enemyRes: Enemy

@export var player: Node2D

@onready var navAgent: NavigationAgent2D = $Nav


func _physics_process(_delta: float) -> void:
	if not player:
		return
	
	navAgent.target_position = player.global_position
	
	if navAgent.is_navigation_finished():
		velocity = Vector2.ZERO
		move_and_slide()
		return
	
	var next_pos: Vector2 = navAgent.get_next_path_position()
	var direction: Vector2 = global_position.direction_to(next_pos)
	velocity = direction * enemyRes.enemySpeed
	move_and_slide()


func reload_sprite():
	pass
