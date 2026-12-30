# Titre: Enemy
# Auteur: Kayros Steelhand (Louan Baconnier)

extends CharacterBody2D


@export var death_scene: PackedScene
@export var death_scene_nogore: PackedScene

@onready var sprite = $Visual/Sprite
@onready var attackZone = $AttackZone
@onready var attackSpeed = $AttackSpeed
@onready var sfx = $SoundEffect

@export var enemyRes: Enemy

@export var damageIndicator: PackedScene
@export var projectileScene: PackedScene

@export var player: Node2D

@onready var navAgent: NavigationAgent2D = $Nav

var current_health: int

var speed_factor: float = 1.0 # 0.5 = 50% speed, 0.25 = 25%, etc... Applied to movement when under status effects.


var can_attack: bool = true
var _winding_up: bool = false
var _dead: bool = false
var stun_time: float = 0.0


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	reload_sprite()
	current_health = enemyRes.enemyHealth


func _physics_process(delta: float) -> void:
	# Health Check
	if current_health <= 0:
		die()
		return
	
	if stun_time > 0.0:
		stun_time -= delta
		return
	
	attack()
	
	if enemyRes.enemyType == 0:
		navigation()
	else:
		var dist_to_player = global_position.distance_to(player.global_position)
		if dist_to_player <= (enemyRes.range_to_keep - 10) or dist_to_player >= (enemyRes.range_to_keep + 10):
			navigation()
		else:
			attack()
	
	look_at(player.global_position)


func navigation(): # Navigation AI
	if not player:
		return
	
	# Au contact, on s'arrête au lieu de pousser dans le joueur.
	if enemyRes.enemyType == 0 and global_position.distance_to(player.global_position) <= $Col.shape.radius + 25.0:
		velocity = Vector2.ZERO
		return
	
	if enemyRes.enemyType == 0 or global_position.distance_to(player.global_position) > enemyRes.range_to_keep:
		navAgent.target_position = player.global_position
	else:
		var away_dir := player.global_position.direction_to(global_position)
		var desired_spot := player.global_position + away_dir * enemyRes.range_to_keep
		navAgent.target_position = desired_spot
	
	if navAgent.is_navigation_finished():
		velocity = Vector2.ZERO
		move_and_slide()
		return
	
	var next_pos: Vector2 = navAgent.get_next_path_position()
	var direction: Vector2 = global_position.direction_to(next_pos)
	velocity = direction * enemyRes.enemySpeed * speed_factor
	move_and_slide()


func attack():
	if enemyRes.enemyAttack.attackDelay > 0.0: # Sinon, garde le délai de la scène.
		attackSpeed.wait_time = enemyRes.enemyAttack.attackDelay
	if can_attack:
		if enemyRes.enemyAttack.attackMelee:
			if not _winding_up and _player_in_reach():
				_melee_attack()
		elif enemyRes.enemyAttack.attackRanged:
			var projectile = projectileScene.instantiate()
			projectile.Spell = enemyRes.enemyAttack.rangedProjectile
			get_parent().get_parent().add_child(projectile)
			projectile.Spell = enemyRes.enemyAttack.rangedProjectile
			projectile.global_transform = global_transform
			projectile.enemySpell = true
			projectile.shooter = self
			can_attack = false
			attackSpeed.start()


func _player_in_reach() -> bool:
	return attackZone.get_overlapping_bodies().any(func(b): return b.is_in_group("Player"))


func _melee_attack() -> void:
	_winding_up = true
	can_attack = false
	sprite.modulate = Color(1.0, 0.55, 0.55) # Annonce du coup.
	await get_tree().create_timer(enemyRes.enemyAttack.windup, false).timeout
	sprite.modulate = Color.WHITE
	_winding_up = false
	for body in attackZone.get_overlapping_bodies():
		if body.is_in_group("Player"):
			if body.damage(enemyRes.enemyAttack.meleeDamage) and body.thorns > 0:
				damage(body.thorns)
	attackSpeed.start()


func reload_sprite():
	sprite.set_texture(enemyRes.enemySprite)


func show_damage(amount, critical = false):
	var dmg_display = damageIndicator.instantiate()
	get_parent().add_child(dmg_display)
	if critical == true:
		dmg_display.label_settings.font_color = Color(0.78, 0.0, 0.0, 1.0)
	else:
		dmg_display.label_settings.font_color = Color(1.0, 1.0, 1.0, 1.0)
	dmg_display.global_position = global_position
	dmg_display.display_nb = amount
	dmg_display.reload_display()


func damage(amount, element: StringName = &"physical", critical = false, source: Node2D = null):
	var adjusted: int = amount
	if element in enemyRes.weakElements:
		adjusted = ceili(float(amount) * 1.25)
	elif element in enemyRes.resistantElements:
		adjusted = floori(float(amount) * 0.75)
	current_health -= adjusted
	show_damage(adjusted, critical)
	HitFlash.flash([sprite])


func stun(duration: float) -> void:
	stun_time = duration
	HitFlash.flash([sprite], Color.YELLOW)


func die():
	if _dead:
		return
	_dead = true
	Achievements.increment_stat(&"kills")
	var death
	if Settings.blood_enabled:
		death = death_scene.instantiate()
	else:
		death = death_scene_nogore.instantiate()
	get_parent().get_parent().add_child(death)
	death.global_position = global_position
	player.add_ground_blood(global_position, enemyRes.bloodSprite, enemyRes.bloodColor)
	player.on_kill()
	player.add_coins(randi_range(enemyRes.enemyCoinMin, enemyRes.enemyCoinMax))
	player.add_xp(enemyRes.enemyXp)
	queue_free()


func _on_attack_speed_timeout() -> void:
	can_attack = true
