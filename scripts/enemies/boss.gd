# Titre: Boss
# Auteur: Kayros Steelhand (Louan Baconnier)

extends CharacterBody2D


@onready var sprite = $Visual/Sprite
@onready var attackZone = $AttackZone
@onready var attackSpeed = $AttackSpeed
@onready var anim = $Animation
@onready var parts = $Visual/Parts
@onready var sfx = $SoundEffect

@export var bossRes: Boss
@export var current_attack: int = 0

@export var damageIndicator: PackedScene
@export var projectileScene: PackedScene

@export var player: Node2D

@onready var navAgent: NavigationAgent2D = $Nav

var current_health: int

var speed_factor: float = 1.0 # 0.5 = 50% speed, 0.25 = 25%, etc... Applied to movement when under status effects.


var can_attack: bool = true
var is_attacking: bool = false


func _ready() -> void:
	reload_sprite()
	current_health = bossRes.enemyHealth


func _physics_process(_delta: float) -> void:
	# Health Check
	if global_position.distance_to(player.global_position) < 100:
		attack()
	
	
	
	if current_health <= 0:
		die()
	
	if not is_attacking:
		navigation()
	#else:
		#var dist_to_player = global_position.distance_to(player.global_position)
		#if dist_to_player <= (bossRes.range_to_keep - 10) or dist_to_player >= (bossRes.range_to_keep + 10):
		#navigation()
		#else:
		#	attack()
	look_at(player.global_position)


func navigation(): # Navigation AI
	if not player:
		return
	
#if bossRes.enemyType == 0 or global_position.distance_to(player.global_position) > bossRes.range_to_keep:
	navAgent.target_position = player.global_position
	#else:
	#	var away_dir := player.global_position.direction_to(global_position)
	#	var desired_spot := player.global_position + away_dir * bossRes.range_to_keep
	#	navAgent.target_position = desired_spot
	
	if navAgent.is_navigation_finished():
		velocity = Vector2.ZERO
		move_and_slide()
		return
	
	var next_pos: Vector2 = navAgent.get_next_path_position()
	var direction: Vector2 = global_position.direction_to(next_pos)
	velocity = direction * bossRes.enemySpeed * speed_factor
	move_and_slide()


func attack():
	var c_attack = bossRes.bossPattern[current_attack]
	attackSpeed.wait_time = c_attack.attackDelay
	if can_attack:
		anim.play(bossRes.patternAnims[current_attack])
		is_attacking = true
		if c_attack.attackMelee:
			sfx.stream = c_attack.attackSoundMiss[randi_range(0, (len(c_attack.attackSoundMiss) - 1))]
			sfx.play()
			#attackZone.get_child(0).shape = c_attack.meleeArea
			#attackZone.get_child(0).position = c_attack.meleePos
			var bodies = attackZone.get_overlapping_bodies()
			print("BODIES = ", bodies)
			for body in bodies:
				if body.is_in_group("Player"):
					body.damage(c_attack.meleeDamage)
					sfx.stream = c_attack.attackSoundHit[randi_range(0, (len(c_attack.attackSoundHit) - 1))]
					sfx.play()
		elif c_attack.attackRanged:
			var projectile = projectileScene.instantiate()
			projectile.Spell = c_attack.rangedProjectile
			get_parent().add_child(projectile)
			projectile.Spell = c_attack.rangedProjectile
			projectile.global_transform = global_transform
			projectile.enemySpell = true
		can_attack = false
		attackSpeed.start()
		current_attack += 1
		if current_attack >= len(bossRes.bossPattern):
			current_attack = 0


func reload_sprite():
	sprite.set_texture(bossRes.enemySprite)
	var sprite_parts = parts.get_children()
	for idx in len(bossRes.parts):
		sprite_parts[idx].set_texture(bossRes.parts[idx])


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
	player.add_xp(bossRes.enemyXp)
	queue_free()


func _on_attack_speed_timeout() -> void:
	can_attack = true


func _on_animation_animation_finished(anim_name: StringName) -> void:
	if "attack_" in anim_name:
		is_attacking = false


func _on_attack_zone_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player") and is_attacking:
		var c_attack = bossRes.bossPattern[current_attack]
		body.damage(c_attack.meleeDamage)
		sfx.stream = c_attack.attackSoundHit[randi_range(0, (len(c_attack.attackSoundHit) - 1))]
		sfx.play()
