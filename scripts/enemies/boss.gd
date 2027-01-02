# Titre: Boss
# Auteur: Kayros Steelhand (Louan Baconnier)

extends CharacterBody2D

const AfterImage := preload("res://scripts/effects/after_image.gd")
const AttackMarker := preload("res://scripts/enemies/attack_marker.gd")
const CHASE_TIME := 3.0 ## Poursuite avant de pouvoir relancer la même attaque.
const MELEE_PREFERRED_RANGE := 135.0
const BOSS_SCENE := preload("res://scenes/enemies/boss.tscn")
const PHASE_LIGHT := preload("res://assets/textures/utils/light.png")
const EMPTY_PART := preload("res://assets/textures/utils/empty.png")


@onready var sprite = $Visual/Sprite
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
var stun_time: float = 0.0
var locks: int = 0 ## Capacités en cours qui immobilisent le boss.
var minions: Array = []
var _casting: bool = false
var _last_attack: int = -1
var _chase_time: float = 0.0 ## Temps passé sans attaque disponible.
var _cooldowns: Dictionary = {} ## index d'attaque -> secondes restantes.
var _forced: int = -1 ## Enchaînement imposé par l'attaque précédente.
var _phase2_spawned: bool = false
var _reaction_elapsed := 0.0
var _last_player_position := Vector2.INF
var _reaction_player_position := Vector2.ZERO
var _last_damage_source: Node2D
var _last_damage_melee := false
var dive_invulnerable := false


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	if not bossRes.isSubBoss:
		add_to_group(&"Bosses") # Barre de vie et musique.
	$Visual.scale *= bossRes.visualScale
	reload_sprite()
	current_health = bossRes.enemyHealth * _player_count()
	await _play_spawn_animation()
	if bossRes.isPaladin:
		_create_shield()


func _physics_process(delta: float) -> void:
	if multiplayer.multiplayer_peer != null and multiplayer.get_unique_id() == 1:
		_choose_nearest_player()
	for idx in _cooldowns:
		_cooldowns[idx] = maxf(0.0, _cooldowns[idx] - delta)
	
	if stun_time > 0.0 and current_health > 0:
		stun_time -= delta
		return
	
	# Health Check
	if _can_start_attack():
		var picked := _pick_attack()
		if picked >= 0:
			current_attack = picked
			_chase_time = 0.0
			attack()
		else:
			_chase_time += delta
	
	
	
	if current_health <= 0:
		die()
	
	if not is_attacking and not _winding_up and locks == 0:
		navigation()
	#else:
		#var dist_to_player = global_position.distance_to(player.global_position)
		#if dist_to_player <= (bossRes.range_to_keep - 10) or dist_to_player >= (bossRes.range_to_keep + 10):
		#navigation()
		#else:
		#	attack()
	if not _winding_up and locks == 0:
		look_at(player.global_position)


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


## On attend la fin de l'animation : la couper laisserait des sprites déformés.
func _can_start_attack() -> bool:
	return can_attack and not is_attacking and not _winding_up and not _casting and locks == 0


## Prochaine attaque à portée, dans l'ordre du pattern (-1 : aucune).
## Un saut ne relance pas la dernière attaque avant CHASE_TIME, pour éviter de tirer en boucle.
func _pick_attack() -> int:
	var distance := global_position.distance_to(player.global_position)
	var count := bossRes.bossPattern.size()
	if count == 0:
		return -1
	if _forced >= 0:
		if _cooldowns.get(_forced, 0.0) > 0.0:
			_forced = -1
		else:
			if distance <= _reach(bossRes.bossPattern[_forced]):
				return _forced
			if _chase_time < CHASE_TIME:
				return -1 # On se rapproche pour placer l'enchaînement.
			_forced = -1
	var preferred_melee := _preferred_melee_index()
	if preferred_melee >= 0 and distance <= _reach(bossRes.bossPattern[preferred_melee]):
		for offset in count:
			var idx := (current_attack + offset) % count
			var attack := bossRes.bossPattern[idx]
			if idx == preferred_melee and attack.attackMelee and attack.abilities.is_empty() and _cooldowns.get(idx, 0.0) <= 0.0:
				if offset > 0 and idx == _last_attack and _chase_time < CHASE_TIME:
					continue
				return idx
	for offset in count:
		var idx := (current_attack + offset) % count
		if _cooldowns.get(idx, 0.0) > 0.0 or distance > _reach(bossRes.bossPattern[idx]):
			continue
		if offset > 0 and idx == _last_attack and _chase_time < CHASE_TIME:
			continue
		return idx
	return -1


func _next_attack() -> Variant:
	if bossRes.bossPattern.is_empty():
		return null
	if _forced >= 0:
		return bossRes.bossPattern[_forced]
	var count := bossRes.bossPattern.size()
	for offset in count:
		var idx := (current_attack + offset) % count
		if _cooldowns.get(idx, 0.0) <= 0.0:
			return bossRes.bossPattern[idx]
	return bossRes.bossPattern[current_attack]


## Distance à laquelle le boss peut lancer l'attaque.
func _reach(attack_data: EnemyAttack) -> float:
	if attack_data.triggerRange > 0.0:
		return attack_data.triggerRange
	if not attack_data.abilities.is_empty():
		return 600.0
	if attack_data.attackMelee:
		return 100.0
	return attack_data.rangedDistance


func navigation(): # Navigation AI
	if not player:
		return
	
	# Attaque à distance à venir : inutile d'approcher plus que sa portée.
	var next: Variant = _next_attack()
	if next == null:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	var is_melee: bool = next.attackMelee and next.abilities.is_empty()
	var melee_idx := _preferred_melee_index()
	var distance := global_position.distance_to(player.global_position)
	if melee_idx >= 0:
		if distance > _reach(bossRes.bossPattern[melee_idx]):
			navAgent.target_position = player.global_position
			var next_pos := navAgent.get_next_path_position()
			var direction := global_position.direction_to(next_pos)
			velocity = direction * bossRes.enemySpeed * speed_factor
			move_and_slide()
			return
		if is_melee:
			velocity = Vector2.ZERO
			return
	if not is_melee and global_position.distance_to(player.global_position) <= _reach(next) - 10.0:
		velocity = Vector2.ZERO
		return
	
#if bossRes.enemyType == 0 or global_position.distance_to(player.global_position) > bossRes.range_to_keep:
	navAgent.target_position = player.global_position
	#else:
	#	var away_dir := player.global_position.direction_to(global_position)
	#	var desired_spot := player.global_position + away_dir * bossRes.range_to_keep
	#	navAgent.target_position = desired_spot
	
	if navAgent.is_navigation_finished() or global_position.distance_to(player.global_position) <= $Col.shape.radius + 25.0:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	
	var next_pos: Vector2 = navAgent.get_next_path_position()
	var direction: Vector2 = global_position.direction_to(next_pos)
	velocity = direction * bossRes.enemySpeed * speed_factor
	move_and_slide()


func _preferred_melee_index() -> int:
	var count := bossRes.bossPattern.size()
	for offset in count:
		var idx := (current_attack + offset) % count
		var attack := bossRes.bossPattern[idx]
		if attack.attackMelee and attack.abilities.is_empty() and _cooldowns.get(idx, 0.0) <= 0.0:
			return idx
	return -1


func attack():
	if not _can_start_attack():
		return
	var c_attack = bossRes.bossPattern[current_attack]
	var anim_name: String = bossRes.patternAnims[current_attack] if current_attack < bossRes.patternAnims.size() else ""
	var used: int = current_attack
	_last_attack = used
	_forced = -1
	current_attack = (current_attack + 1) % len(bossRes.bossPattern)
	can_attack = false
	
	if not c_attack.attackMelee or not c_attack.abilities.is_empty():
		_start_trail(c_attack, anim_name)
	
	if not c_attack.abilities.is_empty():
		await _cast_abilities(c_attack, anim_name)
	elif c_attack.attackMelee:
		await _melee_attack(c_attack, anim_name)
	else:
		if anim.has_animation(anim_name):
			is_attacking = true
			anim.play(anim_name)
		if c_attack.attackRanged:
			shoot(c_attack.rangedProjectile, global_rotation, c_attack)
			_shake(c_attack)
	_cooldowns[used] = c_attack.cooldown # Compté à partir de la fin de l'attaque.
	if c_attack.followUp >= 0 and c_attack.followUp < bossRes.bossPattern.size():
		_forced = c_attack.followUp
	if c_attack.attackDelay > 0.0:
		attackSpeed.start(c_attack.attackDelay)
	else: # Un Timer refuse une durée nulle.
		can_attack = true


func shoot(data: Projectile, angle: float, attack: EnemyAttack = null) -> void:
	var projectile = projectileScene.instantiate()
	projectile.Spell = data
	projectile.enemySpell = true
	projectile.shooter = self
	if attack != null:
		projectile.parry_stuns_boss = attack.parryStunsBoss
		projectile.parry_stun_duration = attack.parryStunDuration
		projectile.player_movement_stun = attack.playerMovementStun
		projectile.player_knockback = attack.playerKnockback
	get_parent().get_parent().add_child(projectile) # Hors de "Enemies" : ne compte pas dans la vague.
	projectile.global_position = global_position
	projectile.rotation = angle


func _cast_abilities(c_attack: EnemyAttack, anim_name: String) -> void:
	_casting = true
	if anim.has_animation(anim_name):
		is_attacking = true
		anim.play(anim_name)
	for ability in c_attack.abilities:
		if ability == null:
			continue
		var ability_instance := ability.duplicate(true)
		ability_instance.shake_strength = c_attack.shake_strength
		ability_instance.shake_duration = c_attack.shake_duration
		ability_instance.shake_freeze = c_attack.shake_freeze
		if ability.waitForEnd:
			await ability_instance.cast(self, c_attack.damageMultiplier)
		else:
			ability_instance.cast(self, c_attack.damageMultiplier)
	_casting = false


func _start_trail(c_attack: EnemyAttack, anim_name: String) -> void:
	var sprites: Array = []
	for i in parts.get_child_count():
		if c_attack.trailParts & (1 << i):
			sprites.append(parts.get_child(i))
	var duration := c_attack.trailDuration
	if duration <= 0.0 and anim.has_animation(anim_name):
		duration = anim.get_animation(anim_name).length
	AfterImage.start(self, sprites, maxf(duration, 0.2), c_attack.trailColor, get_parent().get_parent())


## Annonce la zone, puis frappe exactement cette zone.
func _melee_attack(c_attack: EnemyAttack, anim_name: String) -> void:
	_winding_up = true # Le boss ne bouge et ne tourne plus : on peut esquiver.
	
	# Trajet du coup, lu dans l'animation (position de départ -> bras tendu).
	if not anim.has_animation(anim_name):
		push_warning("Attaque de mêlée sans animation : ignorée.")
		_winding_up = false
		return
	var animation: Animation = anim.get_animation(anim_name)
	var track := animation.find_track(^"AttackZone/Col:position", Animation.TYPE_VALUE)
	var keys := animation.track_get_key_count(track) if track >= 0 else 0
	# Sans trajet dans l'animation : la zone est placée sur meleePos (ou sur la zone d'attaque).
	var from: Vector2 = c_attack.meleePos
	if from == Vector2.ZERO:
		from = $AttackZone/Col.position
	var to := from
	var hit_delay := 0.15
	if keys > 0:
		from = animation.track_get_key_value(track, 0)
		to = from
	if keys > 1:
		to = animation.track_get_key_value(track, 1)
		hit_delay = animation.track_get_key_time(track, 1)
	
	var marker := AttackMarker.new()
	marker.from = from
	marker.to = to
	marker.radius = c_attack.meleeRadius
	marker.z_index = 1 # Au-dessus du boss, sinon la zone est cachée.
	add_child(marker)
	marker.create_tween().tween_property(marker, "progress", 1.0, c_attack.windup + hit_delay)
	_tint(Color(1.0, 0.55, 0.55))
	
	await get_tree().create_timer(c_attack.windup, false).timeout
	_tint(Color.WHITE) 
	is_attacking = true
	anim.play(anim_name)
	_start_trail(c_attack, anim_name)
	_play_random(c_attack.attackSoundMiss)
	
	await get_tree().create_timer(hit_delay, false).timeout
	_shake(c_attack)
	var body: CollisionShape2D = player.get_node("Collider")
	if marker.touches(body.global_position, body.shape.radius):
		var damaged = player.damage(c_attack.meleeDamage)
		if damaged:
			if player.thorns > 0:
				damage(player.thorns)
			_play_random(c_attack.attackSoundHit)
			player.apply_movement_hit(c_attack.playerMovementStun, global_position.direction_to(player.global_position), c_attack.playerKnockback)
		elif player.last_damage_parried:
			if c_attack.parryStunsBoss:
				stun(c_attack.parryStunDuration)
			player.apply_movement_hit(c_attack.playerMovementStun, global_position.direction_to(player.global_position), c_attack.playerKnockback)
	marker.queue_free()
	_winding_up = false


func _tint(color: Color) -> void:
	$Visual/Sprite.modulate = color
	parts.modulate = color


func _shake(attack: EnemyAttack) -> void:
	if attack.shake_strength <= 0.0 or attack.shake_duration <= 0.0:
		return
	Cinematic.shake(attack.shake_strength, attack.shake_duration)
	if attack.shake_freeze:
		Cinematic.freeze_frame()


func _play_random(sounds: Array) -> void:
	if sounds.is_empty():
		return
	sfx.stream = sounds.pick_random()
	sfx.play()


func reload_sprite():
	sprite.set_texture(bossRes.enemySprite)
	_setup_glowmap()
	var sprite_parts = parts.get_children()
	for idx in sprite_parts.size():
		var texture: Texture = EMPTY_PART
		if idx < bossRes.parts.size() and bossRes.parts[idx] != null:
			texture = bossRes.parts[idx]
		sprite_parts[idx].set_texture(texture)
		var position := Vector2.ZERO
		if texture != EMPTY_PART and idx < bossRes.parts_pos.size():
			position = bossRes.parts_pos[idx]
		sprite_parts[idx].position = position
		if idx < bossRes.parts_scale.size():
			sprite_parts[idx].scale = bossRes.parts_scale[idx]
		_setup_part_glowmap(sprite_parts[idx], idx)
	_setup_part_particles()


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
	glow.texture = bossRes.glowmap
	glow.visible = bossRes.glowmap != null
	if bossRes.glowmap != null:
		var material := CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = material
		var intensity := bossRes.lightmap_intensity
		var tint := bossRes.lightmap_tint
		glow.modulate = tint * Color(1 * intensity, 1 * intensity, 1 * intensity, 1)
		glow.self_modulate = tint * Color(1 * intensity, 1 * intensity, 1 * intensity, 1.0)


func _setup_part_particles() -> void:
	var sprite_parts := parts.get_children()
	for index in bossRes.part_particles.size():
		if index >= bossRes.part_particle_indices.size() or index >= bossRes.part_particle_positions.size():
			break
		var part_index := bossRes.part_particle_indices[index]
		if part_index < 0 or part_index >= sprite_parts.size():
			continue
		var scene := bossRes.part_particles[index]
		if scene == null:
			continue
		var particles := scene.instantiate()
		if particles == null:
			push_warning("Boss part particle scene could not be instantiated.")
			continue
		sprite_parts[part_index].add_child(particles)
		if particles is Node2D:
			particles.position = bossRes.part_particle_positions[index]
		if particles is GPUParticles2D or particles is CPUParticles2D:
			particles.emitting = true


func _play_spawn_animation() -> void:
	if bossRes.spawn_sound != null:
		sfx.stream = bossRes.spawn_sound
		sfx.play()
	if bossRes.spawn_scene == null:
		return
	var entrance := bossRes.spawn_scene.instantiate()
	if entrance == null:
		push_warning("Boss spawn scene could not be instantiated.")
		return
	entrance.process_mode = Node.PROCESS_MODE_ALWAYS
	get_parent().get_parent().add_child(entrance)
	if entrance is Node2D:
		entrance.global_position = global_position
	if entrance is CanvasItem:
		entrance.z_index = 100
	set_physics_process(false)
	set_process(false)
	if bossRes.spawn_hide_boss:
		visible = false
	var player := entrance as AnimationPlayer
	if player == null:
		player = entrance.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var animation_name := String(bossRes.spawn_animation)
	if player != null:
		if animation_name.is_empty():
			var animations := player.get_animation_list()
			if not animations.is_empty():
				animation_name = animations[0]
		if not animation_name.is_empty() and player.has_animation(animation_name):
			player.play(animation_name)
			await player.animation_finished
		else:
			await get_tree().create_timer(bossRes.spawn_duration, false).timeout
	else:
		await get_tree().create_timer(bossRes.spawn_duration, false).timeout
	if is_instance_valid(entrance):
		entrance.queue_free()
	set_physics_process(true)
	set_process(true)
	if bossRes.spawn_hide_boss:
		visible = true


func _player_count() -> int:
	var multiplayer_api := get_tree().get_multiplayer()
	if multiplayer_api == null or multiplayer_api.multiplayer_peer == null or multiplayer_api.multiplayer_peer is OfflineMultiplayerPeer:
		return 1
	return maxi(1, LANNetwork.peer_names.size())


func _setup_part_glowmap(part: Sprite2D, index: int) -> void:
	var glow := part.get_node_or_null("GlowMap") as Sprite2D
	if glow == null:
		glow = Sprite2D.new()
		glow.name = "GlowMap"
		glow.z_index = 1
		part.add_child(glow)
	glow.position = Vector2.ZERO
	glow.rotation = 0.0
	glow.scale = Vector2.ONE
	var texture: Texture2D = null
	if index < bossRes.parts_glowmaps.size():
		texture = bossRes.parts_glowmaps[index]
	glow.texture = texture
	glow.visible = texture != null
	if texture != null:
		var material := CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = material
		var intensity := bossRes.lightmap_intensity
		var tint := bossRes.lightmap_tint
		glow.modulate = tint * Color(intensity, intensity, intensity, 1.0)
		glow.self_modulate = tint * Color(intensity, intensity, intensity, 1.0)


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
	if dive_invulnerable:
		return
	if multiplayer.multiplayer_peer != null and multiplayer.get_unique_id() != 1:
		var source_position := source.global_position if source != null else Vector2.ZERO
		_request_damage.rpc_id(1, amount, element, critical, source_position, melee)
		return
	_apply_damage(amount, element, critical, source, melee)


func _apply_damage(amount, element: StringName, critical, source: Node2D, melee: bool) -> void:
	if dive_invulnerable:
		return
	_last_damage_source = source
	_last_damage_melee = melee
	var adjusted: int = amount
	if element in bossRes.weakElements:
		adjusted = ceili(float(amount) * 1.25)
	elif element in bossRes.resistantElements:
		adjusted = floori(float(amount) * 0.75)
	if bossRes.isPaladin and source != null:
		var from_source := source.global_position - global_position
		if from_source.dot(global_transform.x) > 0.0:
			adjusted = floori(float(adjusted) * (1.0 - bossRes.shieldResistance))
	current_health -= adjusted
	show_damage(adjusted, critical)
	HitFlash.flash([sprite] + parts.get_children())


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


func _create_shield() -> void:
	var shield := Polygon2D.new()
	shield.name = "PaladinShield"
	shield.polygon = PackedVector2Array([Vector2(-12, -28), Vector2(20, -28), Vector2(28, 0), Vector2(20, 28), Vector2(-12, 28)])
	shield.position = Vector2(42, 0)
	shield.color = Color(0.35, 0.48, 0.65)
	shield.z_index = 3
	$Visual.add_child(shield)


func stun(duration: float) -> void:
	var effect := StatusEffect.new()
	effect.effect_name = "Stun"
	effect.kind = StatusEffect.Kind.STUN
	effect.tint = Color(1.0, 0.85, 0.2)
	effect.apply(self, get_tree(), duration)
	HitFlash.flash([sprite] + parts.get_children(), Color.YELLOW)


func die():
	if _dead:
		return
	_dead = true
	if not _phase2_spawned and bossRes.phase2 != null:
		_spawn_phase2()
		queue_free()
		return
	Achievements.increment_stat(&"kills")
	var killer := _last_damage_source if is_instance_valid(_last_damage_source) else player
	killer.add_ground_blood(global_position, bossRes.bloodSprite, bossRes.bloodColor)
	killer.on_kill()
	QuestManager.record_enemy_kill(bossRes.enemyName)
	killer.add_xp(bossRes.enemyXp)
	if bossRes.has_ragdoll:
		var death_velocity := Vector2.ZERO
		if is_instance_valid(killer):
			death_velocity = killer.global_position.direction_to(global_position) * 900.0
		create_ragdoll(bossRes, death_velocity)
	killer.add_coins(randi_range(bossRes.enemyCoinMin, bossRes.enemyCoinMax))
	killer.add_ichor(randi_range(bossRes.ichorMin, bossRes.ichorMax))
	if not bossRes.isSubBoss:
		killer.boss_reward(bossRes, global_position)
	queue_free()

func create_ragdoll(ress, death_velocity: Vector2 = Vector2.ZERO):
	for corpse in ress.ragdollList: #randi_range((ress.ragdollAmount - ress.ragdollAmountVariation), (ress.ragdollAmount + ress.ragdollAmountVariation)):
		for i in randi_range((corpse.ragdollAmount - corpse.ragdollAmountVariation), (corpse.ragdollAmount + corpse.ragdollAmountVariation)):
			var ragdoll = ress.ragdollScene.instantiate()
			ragdoll.currentRagdoll = corpse
			ragdoll.death_velocity = death_velocity
			ragdoll.delay_despawn = ress.ragdollDespawnTime
			get_parent().get_parent().add_child(ragdoll)
			ragdoll.global_position = global_position
			ragdoll.rotation = randi_range(-180, 180)

func _spawn_phase2() -> void:
	_phase2_spawned = true
	var phase2_res: Boss = bossRes.phase2.duplicate()
	if phase2_res.enemyAttack != null:
		phase2_res.enemyAttack = phase2_res.enemyAttack.duplicate()
	var pattern: Array[EnemyAttack] = []
	for attack in phase2_res.bossPattern:
		var copy: EnemyAttack = attack.duplicate()
		pattern.append(copy)
	phase2_res.bossPattern = pattern
	var next = BOSS_SCENE.instantiate()
	next.bossRes = phase2_res
	next.player = player
	next.global_position = global_position
	get_parent().add_child(next)
	_phase_effect()


func _phase_effect() -> void:
	var particles := GPUParticles2D.new()
	particles.texture = PHASE_LIGHT
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.amount = 64
	particles.lifetime = 0.75
	particles.position = global_position
	particles.z_index = 10
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	material.emission_sphere_radius = 42.0
	material.direction = Vector3(0.0, 0.0, 0.0)
	material.spread = 180.0
	material.initial_velocity_min = 80.0
	material.initial_velocity_max = 180.0
	material.gravity = Vector3.ZERO
	material.scale_min = 0.05
	material.scale_max = 0.14
	material.color = Color(1.0, 0.18, 0.08)
	particles.process_material = material
	get_parent().add_child(particles)
	particles.emitting = true
	get_tree().create_timer(1.0, false).timeout.connect(particles.queue_free)


func _on_attack_speed_timeout() -> void:
	can_attack = true


func _on_animation_animation_finished(anim_name: StringName) -> void:
	if "attack_" in anim_name:
		is_attacking = false
