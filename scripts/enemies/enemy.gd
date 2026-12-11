# Titre: Enemy
# Auteur: Kayros Steelhand (Louan Baconnier)

extends CharacterBody2D


@onready var sprite = $Visual/Sprite
@onready var attackZone = $AttackZone
@onready var attackSpeed = $AttackSpeed


@export var enemyRes: Enemy

@export var damageIndicator: PackedScene

@export var player: Node2D

@onready var navAgent: NavigationAgent2D = $Nav

var current_health: int

var speed_factor: float = 1.0 # 0.5 = 50% speed, 0.25 = 25%, etc... Applied to movement when under status effects.


var can_attack: bool = true


func _ready() -> void:
	reload_sprite()
	current_health = enemyRes.enemyHealth


func _physics_process(_delta: float) -> void:
	# Health Check
	attack()
	
	
	if current_health <= 0:
		die()
	
	
	# Navigation AI
	if not player:
		return
	
	look_at(player.global_position)
	navAgent.target_position = player.global_position
	
	if navAgent.is_navigation_finished():
		velocity = Vector2.ZERO
		move_and_slide()
		return
	
	var next_pos: Vector2 = navAgent.get_next_path_position()
	var direction: Vector2 = global_position.direction_to(next_pos)
	velocity = direction * enemyRes.enemySpeed * speed_factor
	move_and_slide()


func attack():
	attackSpeed.wait_time = enemyRes.enemyAttack.attackDelay
	if can_attack:
		var bodies = attackZone.get_overlapping_bodies()
		for body in bodies:
			if body.is_in_group("Player"):
				body.damage(enemyRes.enemyAttack.meleeDamage)
				can_attack = false
				attackSpeed.start()


func reload_sprite():
	sprite.set_texture(enemyRes.enemySprite)


func show_damage(amount):
	var dmg_display = damageIndicator.instantiate()
	get_parent().add_child(dmg_display)
	dmg_display.global_position = global_position
	dmg_display.display_nb = amount
	dmg_display.reload_display()


func damage(amount):
	current_health -= amount
	show_damage(amount)


func die():
	player.add_xp(enemyRes.enemyXp)
	queue_free()


func _on_attack_speed_timeout() -> void:
	can_attack = true
