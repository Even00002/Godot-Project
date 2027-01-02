# Titre: Enemy
# Auteur: Kayros Steelhand (Louan Baconnier), ClaudeAI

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
var _last_damage_source: Node2D
var _last_damage_melee := false


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	reload_sprite()
	current_health = enemyRes.enemyHealth
	if player == null:
		player = get_tree().get_first_node_in_group(&"Player") as Node2D


func _physics_process(delta: float) -> void:
	if multiplayer.multiplayer_peer != null and multiplayer.get_unique_id() == 1:
		_choose_nearest_player()
	# Health Check
	if current_health <= 0:
		die()
		return
	
	if stun_time > 0.0:
		stun_time -= delta
		return
	
	if player == null:
		return

	attack()
	
	if enemyRes.enemyType == 0:
		navigation(delta)
	else:
		var dist_to_player = global_position.distance_to(player.global_position)
		if dist_to_player <= (enemyRes.range_to_keep - 10) or dist_to_player >= (enemyRes.range_to_keep + 10):
			navigation(delta)
		else:
			attack()
	
	if player != null:
		var target_angle := global_position.angle_to_point(player.global_position)
		if enemyRes.reaction_time <= 0.0:
			rotation = target_angle
		else:
			var turn_speed := PI / enemyRes.reaction_time
			rotation = rotate_toward(rotation, target_angle, delta * turn_speed)


func _choose_nearest_player() -> void:
	var nearest: Node2D = null
	var nearest_distance := INF
	for candidate in get_tree().get_nodes_in_group(&"Player"):
		var node := candidate as Node2D
		if node == null or not is_instance_valid(node):
			continue
		var distance := global_position.distance_squared_to(node.global_position)
		if distance < nearest_distance:
			nearest = node
			nearest_distance = distance
	if nearest != null:
		player = nearest


func navigation(delta): # Navigation AI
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
	var desired_velocity := direction * enemyRes.enemySpeed * speed_factor
	if enemyRes.reaction_time <= 0.0:
		velocity = desired_velocity
	else:
		var acceleration := enemyRes.enemySpeed / enemyRes.reaction_time
		velocity = velocity.move_toward(desired_velocity, acceleration * delta)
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
	_setup_glowmap()


func _setup_glowmap() -> void:
	var main_sprite := get_node_or_null("Visual/Sprite") as Sprite2D
	if main_sprite == null:
		return
	var glow := main_sprite.get_node_or_null("GlowMap") as Sprite2D
	if glow == null:
		glow = Sprite2D.new()
		glow.name = "GlowMap"
		glow.z_index = 1
		main_sprite.add_child(glow)
	glow.position = Vector2.ZERO
	glow.rotation = 0.0
	glow.scale = Vector2.ONE
	glow.texture = enemyRes.glowmap
	glow.visible = enemyRes.glowmap != null
	if enemyRes.glowmap != null:
		var material := CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = material
		var intensity := enemyRes.lightmap_intensity
		var tint := enemyRes.lightmap_tint
		glow.modulate = tint * Color(1 * intensity, 1 * intensity, 1 * intensity, 1)
		glow.self_modulate = tint * Color(1 * intensity, 1 * intensity, 1 * intensity, 1.0)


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


func damage(amount, element: StringName = &"physical", critical = false, source: Node2D = null, melee: bool = false):
	if multiplayer.multiplayer_peer != null and multiplayer.get_unique_id() != 1:
		var source_position := source.global_position if source != null else Vector2.ZERO
		_request_damage.rpc_id(1, amount, element, critical, source_position, melee)
		return
	_apply_damage(amount, element, critical, source, melee)


func _apply_damage(amount, element: StringName, critical, source: Node2D, melee: bool) -> void:
	_last_damage_source = source
	_last_damage_melee = melee
	var adjusted: int = amount
	if element in enemyRes.weakElements:
		adjusted = ceili(float(amount) * 1.25)
	elif element in enemyRes.resistantElements:
		adjusted = floori(float(amount) * 0.75)
	current_health -= adjusted
	show_damage(adjusted, critical)
	HitFlash.flash([sprite])


@rpc("any_peer", "call_remote", "reliable")
func _request_damage(amount: int, element: StringName, critical: bool, source_position: Vector2, melee: bool) -> void:
	if multiplayer.get_remote_sender_id() == 0:
		return
	var source := _find_player_at(source_position)
	_apply_damage(amount, element, critical, source, melee)


func _find_player_at(source_position: Vector2) -> Node2D:
	if source_position == Vector2.ZERO:
		return null
	var nearest: Node2D = null
	var nearest_distance := 2500.0
	for candidate in get_tree().get_nodes_in_group(&"Player"):
		var node := candidate as Node2D
		if node == null or not is_instance_valid(node):
			continue
		var distance := source_position.distance_squared_to(node.global_position)
		if distance < nearest_distance:
			nearest = node
			nearest_distance = distance
	return nearest


func stun(duration: float) -> void:
	var effect := StatusEffect.new()
	effect.effect_name = "Stun"
	effect.kind = StatusEffect.Kind.STUN
	effect.tint = Color(1.0, 0.85, 0.2)
	effect.apply(self, get_tree(), duration)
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
	var killer := _last_damage_source if is_instance_valid(_last_damage_source) else player
	killer.add_ground_blood(global_position, enemyRes.bloodSprite, enemyRes.bloodColor)
	killer.on_kill()
	if enemyRes.has_ragdoll:
		var death_velocity := Vector2.ZERO
		if is_instance_valid(killer):
			death_velocity = killer.global_position.direction_to(global_position) * 900.0
		create_ragdoll(enemyRes, death_velocity)
	QuestManager.record_enemy_kill(enemyRes.enemyName)
	killer.add_coins(randi_range(enemyRes.enemyCoinMin, enemyRes.enemyCoinMax))
	killer.add_ichor(randi_range(enemyRes.ichorMin, enemyRes.ichorMax))
	killer.add_xp(enemyRes.enemyXp)
	queue_free()


func create_ragdoll(ress, death_velocity: Vector2 = Vector2.ZERO):
	for corpse in ress.ragdollList: #randi_range((ress.ragdollAmount - ress.ragdollAmountVariation), (ress.ragdollAmount + ress.ragdollAmountVariation)):
		for i in randi_range((corpse.ragdollAmount - corpse.ragdollAmountVariation), (corpse.ragdollAmount + corpse.ragdollAmountVariation)):
			var ragdoll = ress.ragdollScene.instantiate()
			ragdoll.currentRagdoll = corpse
			ragdoll.death_velocity = death_velocity
			ragdoll.delay_despawn = ress.ragdollDespawnTime
			get_parent().get_parent().add_child(ragdoll)
			#ragdoll.despawnTimer.set_wait_time(ress.ragdollDespawnTime)
			ragdoll.global_position = global_position
			ragdoll.rotation = randi_range(-180, 180)

func _on_attack_speed_timeout() -> void:
	can_attack = true
