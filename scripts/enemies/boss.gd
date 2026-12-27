# Titre: Boss
# Auteur: Kayros Steelhand (Louan Baconnier)

extends CharacterBody2D

const AttackMarker := preload("res://scripts/enemies/attack_marker.gd")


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
var _winding_up: bool = false
var _dead: bool = false


func _ready() -> void:
	reload_sprite()
	current_health = bossRes.enemyHealth


func _physics_process(_delta: float) -> void:
	# Health Check
	if global_position.distance_to(player.global_position) < 100:
		attack()
	
	
	
	if current_health <= 0:
		die()
	
	if not is_attacking and not _winding_up:
		navigation()
	#else:
		#var dist_to_player = global_position.distance_to(player.global_position)
		#if dist_to_player <= (bossRes.range_to_keep - 10) or dist_to_player >= (bossRes.range_to_keep + 10):
		#navigation()
		#else:
		#	attack()
	if not _winding_up:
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
	if not can_attack or _winding_up:
		return
	var c_attack = bossRes.bossPattern[current_attack]
	var anim_name: String = bossRes.patternAnims[current_attack]
	current_attack = (current_attack + 1) % len(bossRes.bossPattern)
	can_attack = false
	attackSpeed.wait_time = c_attack.attackDelay
	
	if c_attack.attackMelee:
		await _melee_attack(c_attack, anim_name)
	else:
		is_attacking = true
		anim.play(anim_name)
		if c_attack.attackRanged:
			var projectile = projectileScene.instantiate()
			projectile.Spell = c_attack.rangedProjectile
			projectile.enemySpell = true
			projectile.shooter = self
			get_parent().add_child(projectile)
			projectile.global_transform = global_transform
	attackSpeed.start()


## Annonce la zone, puis frappe exactement cette zone.
func _melee_attack(c_attack: EnemyAttack, anim_name: String) -> void:
	_winding_up = true # Le boss ne bouge et ne tourne plus : on peut esquiver.
	
	# Trajet du coup, lu dans l'animation (position de départ -> bras tendu).
	var animation: Animation = anim.get_animation(anim_name)
	var track := animation.find_track(^"AttackZone/Col:position", Animation.TYPE_VALUE)
	var hit_delay: float = animation.track_get_key_time(track, 1)
	
	var marker := AttackMarker.new()
	marker.from = animation.track_get_key_value(track, 0)
	marker.to = animation.track_get_key_value(track, 1)
	marker.radius = attackZone.get_node("Col").shape.radius
	marker.z_index = 1 # Au-dessus du boss, sinon la zone est cachée.
	add_child(marker)
	marker.create_tween().tween_property(marker, "progress", 1.0, c_attack.windup + hit_delay)
	_tint(Color(1.0, 0.55, 0.55))
	
	await get_tree().create_timer(c_attack.windup, false).timeout
	_tint(Color.WHITE)
	is_attacking = true
	anim.play(anim_name)
	_play_random(c_attack.attackSoundMiss)
	
	await get_tree().create_timer(hit_delay, false).timeout
	var body: CollisionShape2D = player.get_node("Collider")
	if marker.touches(body.global_position, body.shape.radius):
		if player.damage(c_attack.meleeDamage):
			_play_random(c_attack.attackSoundHit)
	marker.queue_free()
	_winding_up = false


func _tint(color: Color) -> void:
	$Visual/Sprite.modulate = color
	parts.modulate = color


func _play_random(sounds: Array) -> void:
	if sounds.is_empty():
		return
	sfx.stream = sounds.pick_random()
	sfx.play()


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
	if _dead:
		return
	_dead = true
	player.add_xp(bossRes.enemyXp)
	player.boss_reward(bossRes)
	queue_free()


func _on_attack_speed_timeout() -> void:
	can_attack = true


func _on_animation_animation_finished(anim_name: StringName) -> void:
	if "attack_" in anim_name:
		is_attacking = false
