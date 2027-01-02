# Titre: Player
# Auteur: Kayros Steelhand (Louan Baconnier)

extends CharacterBody2D


@export var gameover_scene: PackedScene

# Defines resources and scenes slots
@export var upgrade_pool: UpgradePool ## The list of all possible upgrades.
@export var upgradeList: Array[Upgrade] ## The currently unlocked upgrades.
var taken_upgrades: Dictionary = {} ## The currently equipped upgrades, by integers.

@export_group("Spells")
@export var projectileBase: PackedScene
@export var spellList: Array[Spell]
var current_spell = 0
var bonus_chain_targets: int = 0 ## Upgrades : cibles de rebond en plus.
var bonus_splash_radius: float = 0.0 ## Upgrades : rayon de zone en plus.
var bonus_chain_range: float = 0.0 ## Upgrades : portée de rebond électrique en plus.

const AfterImage := preload("res://scripts/effects/after_image.gd")
const MAX_RESISTANCE := 0.75
const BOSS_RARE_BOOST := 3.0
const ParryEffect := preload("res://scripts/player/parry_effect.gd")
const PARRY_SOUND := preload("res://assets/sound/parry_0.mp3")
const FISTS_WEAPON := preload("res://resources/weapons/fists_weapon.tres")
const BONE_FIST_TEXTURE := preload("res://assets/textures/utils/bones_0.png")

var is_parrying: bool = false
var parry_reflects: bool = false ## Upgrade : la parade renvoie les projectiles.
var can_parry: bool = true
var parry_cooldown_duration: float = 0.0
var parry_cooldown_left: float = 0.0
var _rewards: Array = [] ## Récompenses en attente : niveaux et armes.
var _reward_open: bool = false
var blocked_upgrade_tags: Array[StringName] = []
var unlocked_upgrade_tags: Array[StringName] = []
var trinkets: Array[Trinket] = []
var _combo_index: int = 0
var _combo_queued: bool = false
var _trinket_visuals: Array[Node2D] = []
var _trinket_cooldowns: Dictionary = {}
var _hand_animation_base: Dictionary = {}

var perks: Dictionary = {} ## perk -> nombre de fois pris.
var spell_textures: Dictionary = {} ## Upgrade.SpellTarget -> texture.
var thorns: int = 0 ## Dégâts renvoyés aux attaquants de mêlée.
var _ghost_delay: float = 0.0
var dark_orb_bonus: float = 0.0
var last_damage_parried := false
var _movement_stun := 0.0
var blood_level: int = 0
var _blood_decals: Array[Sprite2D] = []
var _ground_blood_decals: Array[Sprite2D] = []

var PUSH_FORCE := 300

const AUTO_AIM_RANGE := 500.0
var touch_actions: Dictionary = {} ## Boutons tactiles : action -> true si maintenue, false pour un seul appui.
var touch_aim: Vector2 = Vector2.ZERO ## Direction visée au doigt (ZERO : visée automatique).
var touch_move: Vector2 = Vector2.ZERO
var touch_interact: bool = false

# Defines variables
@export var movement_speed = 100.0
@export var melee_damage = 10.0

@export_group("Combat stats")
@export var damage_bonus: float = 1.0 ## Multiplies all damage.
@export var damage_resistance: float = 0.0 ## Part of the damage ignored (max 0.75).
@export var spell_cooldown_speed: float = 1.0
@export var crit_chance: float = 0.0
@export var crit_power: float = 1.5 ## Damage multiplier of a critical hit.
var _spell_cooldown_base: float = 0.25

@export_group("Dash")
@export var max_dash: int = 3
@export var dash_reload: float = 5.0
@export var dash_speed: float = 1000.0
@export var dash_duration: float = 0.15
var current_dash: int = 3
var is_dashing: bool = false
var _dash_dir: Vector2 = Vector2.ZERO
var _dash_timer: float = 0.0

@export_group("Upgrades")
@export_range(1, 5) var upgrade_choice_count: int = 3 ## Number of upgrades offered on level up (max 5).


@export_group("Trinkets")



@export_group("Mana")
@export var max_mana = 100.0
@export var mana_regen = 5.0
var current_mana = 100.0

@export_group("Health")
@export var max_health = 100.0
@export var health_regen = 1.0
var current_health = 100.0

@export_group("Weapons")
@export var weapon: Weapon
@export var hand_sprite: Texture

@export_group("Money")
@export var coins: int = 0 ## Currency to buy from traders

# Defines scene paths
@onready var playerSkin = $Visual/CharSprite
@onready var playerEyes = $Visual/Eyes
@onready var playerHairs = $Visual/Hairs
@onready var playerHat = $Visual/Hat
@onready var playerAura = $Visual/Aura

@onready var animNode = $Anim
@onready var meleeZone = $MeleeArea
@onready var spellSpawn = $SpellPoint
@onready var bloodOverlay = $Visual/DamageOverlay
@onready var meleeCooldown = $MeleeCooldown
@onready var spellCooldown = $SpellCooldown
@onready var hurtCooldown = $Invulnerability
@onready var dashReloadTimer = $DashReload

@onready var playerSfx = $PlayerSound
@onready var spellSfx = $SpellSound
@onready var weaponSfx = $WeaponSound

@onready var upgrade_menu = get_parent().get_node_or_null("UpgradeMenu")


# Defines utils local variables
var current_level: int = 0
var xp: int = 0
var xp_to_next_level: int = 10

var can_cast_spell: bool = true
var can_melee: bool = true
var can_be_hurt: bool = true
var is_attacking: bool = false
var _ragdoll_pusher: Area2D
var bone_outgrowth: bool = false
var barehand_melee_multiplier: float = 1.0
var barehand_reach_multiplier: float = 1.0


func _ready() -> void:
	# Vue de dessus : sans sol, on ne reste plus "accroché" aux ennemis.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	_spell_cooldown_base = spellCooldown.wait_time
	_cache_hand_animation_tracks()
	set_weapon()
	Profile.apply_to($Visual)
	for hand in [$Visual/LFist, $Visual/RFist]:
		if hand.texture == hand_sprite:
			hand.self_modulate = Profile.skin
	coins = 0 # Monnaie propre à cette partie.
	current_dash = max_dash
	dashReloadTimer.wait_time = dash_reload
	animNode.animation_finished.connect(_on_anim_finished)
	_create_ragdoll_pusher()
	_apply_endgame_upgrades()


func _physics_process(delta: float) -> void:
	_update_physics()
	_update_trinkets(delta)
	var direction := Input.get_vector("move_west", "move_east", "move_north", "move_south")
	if touch_move != Vector2.ZERO:
		direction = touch_move
	_movement_stun = maxf(0.0, _movement_stun - delta)
	if _movement_stun > 0.0:
		direction = Vector2.ZERO
		velocity = velocity.move_toward(Vector2.ZERO, 1000.0 * delta)
	
	if _movement_stun > 0.0 and is_dashing:
		is_dashing = false
	if is_dashing and _movement_stun <= 0.0:
		_dash_timer -= delta
		velocity = _dash_dir * dash_speed
		_ghost_delay -= delta
		if _ghost_delay <= 0.0:
			_ghost_delay = 0.03
			_spawn_ghost()
		if _dash_timer <= 0.0:
			is_dashing = false
			# Only restore vulnerability if not currently in hurtCooldown
			if hurtCooldown.is_stopped():
				can_be_hurt = true
	else:
		if direction.x:
			velocity.x = direction.x * movement_speed
		else:
			velocity.x = move_toward(velocity.x, 0, movement_speed)
			
		if direction.y:
			velocity.y = direction.y * movement_speed
		else:
			velocity.y = move_toward(velocity.y, 0, movement_speed)
	
	move_and_slide()
	_push_ragdolls()
	
	look_at(_aim_point())
	anims()
	_inputs(direction)


func _create_ragdoll_pusher() -> void:
	_ragdoll_pusher = Area2D.new()
	_ragdoll_pusher.name = "RagdollPusher"
	_ragdoll_pusher.collision_layer = 0
	_ragdoll_pusher.collision_mask = 2
	_ragdoll_pusher.monitorable = false
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 42.0
	shape.shape = circle
	_ragdoll_pusher.add_child(shape)
	add_child(_ragdoll_pusher)


func _push_ragdolls() -> void:
	if _ragdoll_pusher == null or velocity.length_squared() < 1.0:
		return
	var force := clampf(velocity.length() * 0.025, 4.0, 18.0)
	var movement_direction := velocity.normalized()
	for body in _ragdoll_pusher.get_overlapping_bodies():
		if body is RigidBody2D and body.is_in_group(&"Ragdolls"):
			var radial := global_position.direction_to(body.global_position)
			if radial == Vector2.ZERO:
				radial = movement_direction
			var tangent := Vector2(-radial.y, radial.x)
			var push := radial * randf_range(0.85, 1.15)
			push += tangent * randf_range(-0.9, 0.9)
			body.apply_central_impulse(push.normalized() * force * randf_range(0.85, 1.15))


func _just_pressed(action: StringName) -> bool:
	if touch_actions.has(action):
		if not touch_actions[action]:
			touch_actions.erase(action)
		return true
	return Input.is_action_just_pressed(action)


## La souris, ou au tactile : le doigt, puis l'ennemi le plus proche, puis la direction de marche.
func _aim_point() -> Vector2:
	if not Settings.touch_controls:
		return get_global_mouse_position()
	if touch_aim != Vector2.ZERO:
		return global_position + touch_aim * 100.0
	var best: Node2D = null
	var best_dist := AUTO_AIM_RANGE
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		var dist := global_position.distance_to(enemy.global_position)
		if dist < best_dist:
			best = enemy
			best_dist = dist
	if best != null:
		return best.global_position
	if velocity.length() > 1.0:
		return global_position + velocity
	return global_position + global_transform.x * 100.0


func _inputs(move_dir: Vector2) -> void:
	if (_just_pressed("interact") or touch_interact) and not DialogueManager.is_recently_closed():
		touch_interact = false
		var target := nearest_interactable()
		if target != null:
			if target.is_in_group(&"ShopInteractable"):
				target.interact()
			else:
				target.interact(self)
	
	if _just_pressed("dash") and _movement_stun <= 0.0:
		if current_dash > 0 and not is_dashing:
			start_dash(move_dir)

	if _just_pressed("melee_attack"):
		if can_melee:
			_play_weapon_sound(weapon.soundMiss)
			punch()
		elif is_attacking:
			_combo_queued = true
	
	if _just_pressed("parry") and can_parry:
		parry()
	
	if _just_pressed("next_spell"):
		if not current_spell >= int(len(spellList) - 1):
			current_spell += 1
		else:
			current_spell = 0
		print(current_spell)
	
	if _just_pressed("previous_spell"):
		if not current_spell <= 0:
			current_spell -= 1
		else:
			current_spell = int(len(spellList) - 1)
		print(current_spell)
	
	var spell_pressed := _just_pressed("spell_attack")
	var spell_held: bool = bool(touch_actions.get("spell_attack", false)) or Input.is_action_pressed("spell_attack")
	var flame_held: bool = perks.has(&"flamethrower") and not spellList.is_empty() and spellList[current_spell].spellProjectile.splashRadius > 0.0
	if (spell_pressed or (flame_held and spell_held)) and can_cast_spell:
		cast_projectile(spellList[current_spell])


func _update_physics():
	for idx in get_slide_collision_count():
		var c = get_slide_collision(idx)
		if c.get_collider() is RigidBody2D:
			c.get_collider().apply_central_impulse(-c.get_normal() * PUSH_FORCE)


## Objet ou marchand à portée le plus proche (null : aucun).
func nearest_interactable() -> Node2D:
	var best: Node2D = null
	for node in get_tree().get_nodes_in_group(&"ShopInteractable"):
		if is_instance_valid(node) and global_position.distance_to(node.global_position) <= 95.0 and (best == null or global_position.distance_squared_to(node.global_position) < global_position.distance_squared_to(best.global_position)):
			best = node
	for node in get_tree().get_nodes_in_group("Interactables"):
		if is_instance_valid(node) and node.can_interact(self) and (best == null or global_position.distance_squared_to(node.global_position) < global_position.distance_squared_to(best.global_position)):
			best = node
	return best


func start_dash(move_dir: Vector2) -> void:
	current_dash -= 1
	is_dashing = true
	_dash_timer = dash_duration
	can_be_hurt = false
	
	# Dash in movement direction, or toward the aim point if standing still
	if move_dir != Vector2.ZERO:
		_dash_dir = move_dir.normalized()
	else:
		_dash_dir = (_aim_point() - global_position).normalized()
	
	# Start reload timer if not already running
	if dashReloadTimer.is_stopped():
		dashReloadTimer.start(dash_reload)


func _play_weapon_sound(sounds: Array) -> void:
	if sounds.is_empty():
		return
	weaponSfx.stream = sounds.pick_random()
	weaponSfx.play()


func parry() -> void:
	can_parry = false
	is_parrying = true
	parry_cooldown_duration = weapon.parryCooldown
	parry_cooldown_left = weapon.parryCooldown
	$Visual.modulate = Color(1.0, 0.95, 0.5)
	get_tree().create_timer(weapon.parryCooldown, false).timeout.connect(func():
		can_parry = true
		parry_cooldown_left = 0.0)
	await get_tree().create_timer(weapon.parryWindow, false).timeout
	is_parrying = false
	$Visual.modulate = Color.WHITE


func _parry_feedback() -> void:
	var effect := ParryEffect.new()
	get_parent().add_child(effect)
	effect.global_position = spellSpawn.global_position # Devant le joueur.
	effect.play($PlayerCam)


func _cache_hand_animation_tracks() -> void:
	_hand_animation_base.clear()
	for animation_name in animNode.get_animation_list():
		var animation: Animation = animNode.get_animation(animation_name)
		var tracks := {}
		for track_idx in animation.get_track_count():
			var path := String(animation.track_get_path(track_idx))
			if path != "Visual/LFist:position" and path != "Visual/RFist:position":
				continue
			var values: Array[Vector2] = []
			for key_idx in animation.track_get_key_count(track_idx):
				values.append(animation.track_get_key_value(track_idx, key_idx))
			tracks[track_idx] = values
		_hand_animation_base[animation_name] = tracks


func _apply_hand_animation_offsets() -> void:
	for animation_name in _hand_animation_base:
		var animation: Animation = animNode.get_animation(animation_name)
		var tracks: Dictionary = _hand_animation_base[animation_name]
		for track_idx in tracks:
			var path := String(animation.track_get_path(track_idx))
			var offset := weapon.leftHandOffset if path == "Visual/LFist:position" else weapon.rightHandOffset
			var values: Array = tracks[track_idx]
			for key_idx in values.size():
				animation.track_set_key_value(track_idx, key_idx, values[key_idx] + offset)


func set_weapon():
	var bone_fists := bone_outgrowth and weapon == FISTS_WEAPON
	if weapon.weaponLSprite != null:
		$Visual/LFist.set_texture(BONE_FIST_TEXTURE if bone_outgrowth else weapon.weaponLSprite)
	else:
		$Visual/LFist.set_texture(BONE_FIST_TEXTURE if bone_outgrowth else hand_sprite)
	$Visual/RFist.set_texture(BONE_FIST_TEXTURE if bone_outgrowth else hand_sprite)
	if weapon.weaponRSprite != null:
		$Visual/RFist/Weapon.set_texture(weapon.weaponRSprite)
		$Visual/RFist/Weapon.show()
	else:
		$Visual/RFist/Weapon.hide()
	$Visual/LFist.position = Vector2(-22, -18) + weapon.leftHandOffset
	$Visual/RFist.position = Vector2(20, -20) + weapon.rightHandOffset
	_apply_hand_animation_offsets()
	for hand in [$Visual/LFist, $Visual/RFist]:
		hand.self_modulate = Profile.skin if hand.texture == hand_sprite else Color.WHITE
	meleeCooldown.set_wait_time(weapon.attackSpeed)
	meleeZone.get_child(0).set_shape(weapon.damageZone)
	meleeZone.get_child(0).position = weapon.zoneOffset
	meleeZone.get_child(0).scale = Vector2(barehand_reach_multiplier, barehand_reach_multiplier) if bone_fists else Vector2.ONE


func anims(): # Animation handling.
	if is_attacking:
		return
		
	if not Input.is_action_pressed("move_east") and not Input.is_action_pressed("move_west") and not Input.is_action_pressed("move_north") and not Input.is_action_pressed("move_south"):
		animNode.play("idle")
	else:
		animNode.play("walk")


func add_xp(quantity):
	xp += quantity
	while xp >= xp_to_next_level:
		xp -= xp_to_next_level
		level_up()


func add_coins(quantity):
	coins += quantity


func add_ichor(quantity: int) -> void:
	Profile.ichor += quantity
	Profile.save()


func add_modif(stat: String, ope: int, value: float):
	print("DEBUG: Modifier ", ope, " to ", stat, " with value ", value)
	if ope == 0:
		set(stat, get(stat) + value)
	if ope == 1:
		set(stat, get(stat) - value)
	if ope == 2:
		set(stat, get(stat) / value)
	if ope == 3:
		set(stat, get(stat) * value)


func punch(): # Melee attack.
	meleeCooldown.start()
	can_melee = false
	
	is_attacking = true
	var combo = weapon.comboAnimations if not weapon.comboAnimations.is_empty() else [weapon.weaponAnim]
	var animation_name: String = combo[_combo_index % combo.size()]
	_combo_index += 1
	animNode.play(animation_name)
	AfterImage.start(self, [$Visual/RFist/Weapon], animNode.get_animation(animation_name).length, weapon.trailColor, get_parent())
	
	var detected = meleeZone.get_overlapping_bodies() # Detects all enemies in the MeleeArea node.
	var targets = []
	
	for detection in detected:
		if detection.is_in_group("Enemies"):
			targets.append(detection)
	
	var dists: Array[Vector2]
	for target in targets:
		var dist = (target.global_position - global_position) # Get the distance between the player and the enemy.
		dists.append(dist)
	
	if not targets.is_empty():
		var idx = dists.find(dists.min())
		var target_hit = targets[idx]
	
		if target_hit != null:
			var crit := randf() < crit_chance
			var amount: float = (melee_damage + weapon.damageBonus) * damage_multiplier() * (crit_power if crit else 1.0)
			if bone_outgrowth and weapon == FISTS_WEAPON:
				amount *= barehand_melee_multiplier
			var element_name := StringName(Weapon.Element.keys()[weapon.weaponElement])
			if perks.has(&"backstab") and _is_behind(target_hit):
				amount *= 1.5
			target_hit.damage(roundi(amount), element_name, crit, self, true)
			if crit:
				HitFlash.flash([target_hit.sprite], Color.RED)
			if perks.has(&"soul_harvest") and target_hit.current_health <= 0:
				current_mana = minf(max_mana, current_mana + 3.0)
			_play_weapon_sound(weapon.soundHit)


# Note : si $Anim est un AnimatedSprite2D, retire "anim_name: StringName" des paramètres
func _on_anim_finished(anim_name: StringName = &"") -> void:
	if anim_name == weapon.weaponAnim or anim_name in weapon.comboAnimations or anim_name == &"":
		is_attacking = false
		if _combo_queued and can_melee:
			_combo_queued = false
			punch()


# Handles player levels
func level_up(rare_boost: float = 1.0):
	current_level += 1
	xp_to_next_level = 10 + (current_level * 2)
	print("LEVEL UP")
	_rewards.append({"boost": rare_boost})
	_next_reward.call_deferred()


## Un boss donne toujours un niveau (upgrades rares favorisées) et son arme.
func boss_reward(boss: Boss, drop_position: Vector2 = Vector2.ZERO) -> void:
	level_up(BOSS_RARE_BOOST)
	var dropped := _roll_boss_weapon(boss)
	if dropped != null and dropped != weapon:
		_spawn_weapon_drop(dropped, drop_position)


func _roll_boss_weapon(boss: Boss) -> Weapon:
	var pool := boss.weaponPool
	if pool.is_empty():
		return boss.bossDrop
	var weights := boss.weaponRarityWeights
	var eligible: Array[Weapon] = []
	var total := 0.0
	for item in pool:
		var weight: float = weights[item.rarity] if item.rarity < weights.size() else 1.0
		if weight > 0.0:
			eligible.append(item)
			total += weight
	if eligible.is_empty():
		return null
	var roll := randf() * total
	for item in eligible:
		roll -= weights[item.rarity] if item.rarity < weights.size() else 1.0
		if roll <= 0.0:
			return item
	return eligible.back()


func _spawn_weapon_drop(found: Weapon, at_position: Vector2 = Vector2.ZERO) -> void:
	var drop := preload("res://scenes/pickups/weapon_pickup.tscn").instantiate()
	drop.weapon_data = found
	get_parent().add_child(drop)
	var origin := at_position if at_position != Vector2.ZERO else global_position
	drop.global_position = origin + Vector2(randf_range(-35, 35), randf_range(-35, 35))


func equip_weapon(found: Weapon, drop_old: bool = true) -> void:
	var old_weapon := weapon
	weapon = found
	is_attacking = false
	set_weapon()
	if drop_old and old_weapon != null:
		_spawn_weapon_drop(old_weapon)


## Affiche les récompenses une par une.
func _next_reward() -> void:
	if _reward_open or _rewards.is_empty():
		return
	var reward: Dictionary = _rewards.pop_front()
	if reward.has("weapon"):
		var menu := preload("res://scenes/ui/weapon_drop_menu.tscn").instantiate()
		get_parent().add_child(menu)
		_reward_open = true
		menu.decided.connect(_on_weapon_decided.bind(reward.weapon))
		menu.open(weapon, reward.weapon)
		return
	var choices := upgrade_pool.roll(upgrade_choice_count, taken_upgrades, reward.boost, blocked_upgrade_tags, unlocked_upgrade_tags)
	if choices.is_empty():
		_next_reward()
		return
	_reward_open = true
	if upgrade_menu != null:
		upgrade_menu.open(choices)


func _on_weapon_decided(equip: bool, found: Weapon) -> void:
	if equip:
		equip_weapon(found)
	_reward_open = false
	_next_reward.call_deferred()


func can_reflect() -> bool:
	return parry_reflects and is_parrying and can_be_hurt


## Renvoie true si les dégâts ont été subis.
func damage(amount: int) -> bool:
	var multiplayer_api := get_tree().get_multiplayer()
	if is_instance_valid(multiplayer_api) and multiplayer_api.multiplayer_peer != null and get_multiplayer_authority() != multiplayer_api.get_unique_id():
		_request_player_damage.rpc_id(get_multiplayer_authority(), amount)
		return false
	return _apply_damage(amount)


func _apply_damage(amount: int) -> bool:
	last_damage_parried = false
	if not can_be_hurt:
		return false
	for item in trinkets:
		if item.effect == Trinket.Effect.AUTO_PARRY and _trinket_cooldowns.get(item, 0.0) <= 0.0:
			_trinket_cooldowns[item] = item.parryCooldown
			_parry_feedback()
			return false
	if is_parrying:
		last_damage_parried = true
		weaponSfx.stream = PARRY_SOUND if weapon.soundParry.is_empty() else weapon.soundParry.pick_random()
		weaponSfx.play()
		_parry_feedback()
		return false
	if amount > 0:
		amount = maxi(1, roundi(amount * (1.0 - clampf(damage_resistance, -1.0, MAX_RESISTANCE))))
	current_health -= amount
	check_health()
	can_be_hurt = false
	hurtCooldown.start()
	return true


@rpc("any_peer", "call_remote", "reliable")
func _request_player_damage(amount: int) -> void:
	if multiplayer.get_remote_sender_id() != 1:
		return
	_apply_damage(amount)


func check_health():
	if current_health <= 0:
		game_over()


func select_random_upgrade():
	pass


# Ranged attack.
func cast_projectile(spell: Spell):
	if spell == null or spell.spellProjectile == null:
		push_error("Cannot cast a spell without a projectile.")
		return
	var cast: Projectile = spell.spellProjectile.duplicate() # Les upgrades ne touchent pas au .tres.
	cast.projectileCost *= spell.spellManaCostMultiplier
	var is_fire := cast.splashRadius > 0.0
	var is_lightning := cast.chainTargets > 0
	var element := Upgrade.SpellTarget.FIRE if is_fire else Upgrade.SpellTarget.LIGHTNING if is_lightning else Upgrade.SpellTarget.ICE
	cast.projectileSprite = spell_textures.get(element, spell_textures.get(Upgrade.SpellTarget.ALL, cast.projectileSprite))
	var angles: Array = [0.0]
	var flame_fan := perks.has(&"flamethrower") and is_fire
	if flame_fan:
		angles.clear()
		var count : int = 7 + perks.get(&"flame_count", 0) * 2
		for i in count:
			angles.append(randf_range(-8.0, 8.0))
		cast.projectileSpeed = roundi(cast.projectileSpeed * (0.65 + 0.25 * perks.get(&"flame_range", 0)))
		cast.splashRadius = 0.0
		cast.projectileCost *= 0.35
	var damage_factor := damage_multiplier()
	
	if perks.has(&"trinity") and not flame_fan:
		angles = [-12.0, 0.0, 12.0]
		damage_factor *= 0.67
		cast.projectileCost *= 1.2
	if is_fire and perks.has(&"nuke"):
		cast.projectileSpeed = roundi(cast.projectileSpeed * 0.6)
		cast.splashRadius *= 3.0
		damage_factor *= 2.0
	if is_lightning:
		damage_factor *= pow(0.75, perks.get(&"overload", 0))
		cast.chainDamageFactor = minf(1.0, cast.chainDamageFactor + 0.1 * perks.get(&"conductor", 0))
		cast.chainRange += bonus_chain_range
	
	var is_ice := not is_fire and not is_lightning
	var crystal := is_ice and perks.has(&"crystal")
	if crystal:
		cast.projectileEffect = null # Plus de ralentissement, mais traverse les ennemis.
		cast.projectileSpeed = roundi(cast.projectileSpeed * 1.5)
	
	if current_mana < cast.projectileCost:
		if not perks.has(&"blood_power") or current_mana > 0.0:
			return
		var health_cost := cast.projectileCost
		current_health -= health_cost
		check_health()
	else:
		current_mana -= cast.projectileCost
	spellCooldown.start(_spell_cooldown_base / maxf(0.2, spell_cooldown_speed * spell.spellCooldownMultiplier))
	can_cast_spell = false
	
	for angle in angles:
		var proj = projectileBase.instantiate()
		proj.Spell = cast
		proj.source_player = self
		if cast.element == Projectile.Element.DARK:
			proj.damage_factor *= 1.0 + dark_orb_bonus
		proj.bonus_chain = bonus_chain_targets + perks.get(&"overload", 0)
		proj.bonus_splash = 0.0 if flame_fan else bonus_splash_radius
		proj.damage_factor = damage_factor * (0.15 if flame_fan else 1.0)
		proj.stun_chance = 0.15 * perks.get(&"static_shock", 0) if is_lightning else 0.0
		proj.freeze_level = perks.get(&"deep_freeze", 0)
		proj.pierce = crystal
		proj.burn_damage = 4 * perks.get(&"napalm", 0) if is_fire else 0
		proj.ground_burn_duration = 2.5 if flame_fan and perks.has(&"flame_scorch") else 0.0
		proj.fork_budget = {"left": 3 * perks.get(&"fork", 0) if is_lightning else 0}
		proj.homing = perks.has(&"brutal_motive")
		proj.random_homing = perks.has(&"collateral_damage")
		proj.crit_chance = crit_chance
		proj.crit_power = crit_power
		get_parent().add_child(proj)
		proj.global_transform = global_transform
		proj.global_position = spellSpawn.global_position
		proj.rotation += deg_to_rad(angle)


func add_perk(perk: StringName) -> void:
	perks[perk] = perks.get(perk, 0) + 1
	if perk == &"blood_thirst":
		health_regen *= 0.5
	elif perk == &"thorns":
		thorns += 10
	elif perk == &"throwing_knives":
		spellList.clear()
		spellList.append(load("res://resources/spells/throwing_knife.tres"))
		max_mana = 5.0
		mana_regen = 1.0
		current_mana = minf(current_mana, max_mana)
	elif perk == &"dark_orb":
		var dark_orb := load("res://resources/spells/dark_orb.tres") as Spell
		if dark_orb != null and not spellList.has(dark_orb):
			spellList.append(dark_orb)
	elif perk == &"poison_dart":
		var poison_dart := load("res://resources/spells/poison_dart.tres") as Spell
		if poison_dart != null and not spellList.has(poison_dart):
			spellList.append(poison_dart)


var _run_ended: bool = false

func game_over():
	if _run_ended:
		return
	_run_ended = true
	var multiplayer_api := get_tree().get_multiplayer()
	if is_instance_valid(multiplayer_api) and multiplayer_api.multiplayer_peer != null:
		set_physics_process(false)
		visible = false
		if multiplayer_api.get_unique_id() == 1:
			get_parent()._report_player_dead(1)
		else:
			get_parent()._report_player_dead.rpc_id(1, get_multiplayer_authority())
		return
	set_physics_process(false)
	Profile.reward(get_parent().current_wave_idx - 1) # La vague en cours ne compte pas.
	Achievements.increment_stat(&"coins_earned", Profile.last_reward)
	var layer := CanvasLayer.new()
	layer.layer = 100
	get_parent().add_child(layer)
	var fade := ColorRect.new()
	fade.color = Color(1, 1, 1, 0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(fade)
	var tween := layer.create_tween()
	tween.tween_property(fade, "color:a", 1.0, 0.55)
	await tween.finished
	get_tree().change_scene_to_packed(gameover_scene)


func respawn(position: Vector2) -> void:
	current_health = max_health
	current_mana = max_mana
	velocity = Vector2.ZERO
	global_position = position
	_run_ended = false
	set_physics_process(true)
	visible = true


@rpc("authority", "call_remote", "reliable")
func _respawn_player(position: Vector2) -> void:
	respawn(position)


## Bonus de dégâts conditionnels.
func damage_multiplier() -> float:
	var bonus := 1.0
	if current_health <= max_health * 0.2:
		bonus += 0.5 * perks.get(&"last_stand", 0)
	if velocity.length() < 1.0:
		bonus += 0.25 * perks.get(&"focus", 0)
	return bonus * maxf(0.1, damage_bonus)


func on_kill() -> void:
	current_health = minf(max_health, current_health + 2.0 * perks.get(&"blood_thirst", 0))


func apply_movement_hit(duration: float, away_from: Vector2, knockback: float) -> void:
	_movement_stun = maxf(_movement_stun, duration)
	if knockback > 0.0:
		velocity += away_from.normalized() * knockback * 100.0


func _is_behind(target: Node2D) -> bool:
	var to_player := global_position - target.global_position
	return to_player.dot(target.global_transform.x) < -0.1


func add_ground_blood(pos: Vector2, bloodsprite: Texture = load("res://assets/textures/utils/blood_decal.png"), bloodcolor: Color = Color(0.45, 0.02, 0.02, randf_range(0.22, 0.64))) -> void:
	if not Settings.blood_enabled:
		return
	if _ground_blood_decals.size() >= 80:
		_ground_blood_decals.pop_front().queue_free()
	var decal := Sprite2D.new()
	decal.texture = bloodsprite
	decal.modulate = bloodcolor
	decal.z_index = -2
	decal.position = pos
	decal.scale = Vector2(randf_range(0.08, 0.18), randf_range(0.08, 0.18))
	decal.rotation = randf_range(-PI, PI)
	get_parent().add_child(decal)
	_ground_blood_decals.append(decal)


## Image rémanente laissée pendant le dash.
func _spawn_ghost() -> void:
	var ghost: Node2D = $Visual.duplicate()
	get_parent().add_child(ghost)
	ghost.global_transform = $Visual.global_transform
	ghost.z_index = -1
	for sprite in ghost.get_children():
		var mat := ShaderMaterial.new()
		mat.shader = HitFlash.SHADER
		mat.set_shader_parameter(&"flash_color", Color(0.4, 0.8, 1.0))
		mat.set_shader_parameter(&"amount", 0.8)
		sprite.material = mat
	ghost.modulate.a = 0.5
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, 0.25)
	tween.tween_callback(ghost.queue_free)


func _on_melee_cooldown_end() -> void:
	can_melee = true
	if _combo_queued and not is_attacking:
		_combo_queued = false
		punch()


func _on_spell_cooldown_end() -> void:
	can_cast_spell = true


func _on_mana_regen_tick() -> void:
	if current_mana + mana_regen <= max_mana:
		current_mana += mana_regen
	else:
		current_mana = max_mana
	
	if current_health + health_regen <= max_health:
		current_health += health_regen
	else:
		current_health = max_health


func _on_upgrade_chosen(upgrade: Upgrade) -> void:
	for effect in upgrade.upgradeEffects:
		add_modif(
			effect.PLAYERSTATS.keys()[effect.targetStat],
			effect.modOperator,
			effect.modValue
			)
		if effect.targetStat == Modifier.PLAYERSTATS.max_dash and effect.modOperator == Modifier.OPERATORS.add:
			current_dash = mini(max_dash, current_dash + roundi(effect.modValue))
	current_health = minf(current_health, max_health)
	current_mana = minf(current_mana, max_mana)
	if upgrade.projectileTexture != null:
		if upgrade.projectileTarget == Upgrade.SpellTarget.ALL:
			spell_textures.clear()
		spell_textures[upgrade.projectileTarget] = upgrade.projectileTexture
	if upgrade.isAdvanced:
		upgrade._apply_effect(self)
	for tag in upgrade.blocksTags:
		if tag not in blocked_upgrade_tags: blocked_upgrade_tags.append(tag)
	for tag in upgrade.unlocksTags:
		if tag not in unlocked_upgrade_tags: unlocked_upgrade_tags.append(tag)
	taken_upgrades[upgrade] = taken_upgrades.get(upgrade, 0) + 1
	Achievements.trigger_upgrade(upgrade, taken_upgrades)
	_reward_open = false
	_next_reward.call_deferred()
	
	# Sync reload timer if dash_reload or max_dash was modified by an upgrade
	dashReloadTimer.wait_time = dash_reload
	if current_dash < max_dash and dashReloadTimer.is_stopped():
		dashReloadTimer.start(dash_reload)


func _apply_endgame_upgrades() -> void:
	var pool := load("res://resources/global/endgame_upgrade_pool.tres") as EndgameUpgradePool
	if pool == null:
		return
	for id in Profile.endgame_upgrades:
		var upgrade := pool.find(id)
		if upgrade == null:
			continue
		if upgrade.source_upgrade != null:
			for effect in upgrade.source_upgrade.upgradeEffects:
				add_modif(effect.PLAYERSTATS.keys()[effect.targetStat], effect.modOperator, effect.modValue)
			if upgrade.source_upgrade.isAdvanced:
				upgrade.source_upgrade._apply_effect(self)
		_apply_endgame_visual(upgrade)


func _apply_endgame_visual(upgrade: EndgameUpgrade) -> void:
	var visual := get_node_or_null("Visual")
	if visual == null:
		return
	var root_name := "EndgameVisual_" + String(upgrade.id)
	var root := visual.get_node_or_null(root_name) as Node2D
	if root == null:
		root = Node2D.new()
		root.name = root_name
		root.z_index = upgrade.render_height
		visual.add_child(root)
	var texture := Sprite2D.new()
	texture.name = "VisualTexture"
	texture.texture = upgrade.visual_texture
	root.add_child(texture)
	if upgrade.glowmap != null:
		var glow := Sprite2D.new()
		glow.name = "GlowMap"
		glow.texture = upgrade.glowmap
		var material := CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = material
		root.add_child(glow)
	if upgrade.lightmap != null:
		var light := Sprite2D.new()
		light.name = "LightMap"
		light.texture = upgrade.lightmap
		var material := CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
		light.material = material
		root.add_child(light)


func _on_invulnerability_timeout() -> void:
	if not is_dashing:
		can_be_hurt = true


func _on_dash_reload_timeout() -> void:
	if current_dash < max_dash:
		current_dash += 1
	
	# Keep reloading until charges are full
	if current_dash < max_dash:
		dashReloadTimer.start(dash_reload)
	else:
		dashReloadTimer.stop()


func add_trinket(item: Trinket) -> bool:
	if trinkets.size() >= 3 or item == null:
		return false
	trinkets.append(item)
	return true


func buy_trader_item(item: Resource) -> bool:
	if item == null:
		return false
	if item is Weapon:
		equip_weapon(item)
	elif item is Trinket:
		if not add_trinket(item):
			return false
	elif item is Upgrade:
		_on_upgrade_chosen(item)
	elif item is Spell:
		if item not in spellList:
			spellList.append(item)
			print("New Spell: ", item)
	else:
		return false
	return true


func collect_weapon(weapon_data: Weapon) -> void:
	if weapon_data != null and weapon_data != weapon:
		equip_weapon(weapon_data)


func _update_trinkets(delta: float) -> void:
	while _trinket_visuals.size() < trinkets.size():
		var visual := preload("res://scenes/player/trinket_visual.tscn").instantiate() as Sprite2D
		add_child(visual)
		visual.scale = Vector2(1, 1)
		_trinket_visuals.append(visual)
	for i in _trinket_visuals.size():
		var visual := _trinket_visuals[i]
		if i >= trinkets.size():
			visual.hide()
			continue
		var item := trinkets[i]
		_trinket_cooldowns[item] = maxf(0.0, _trinket_cooldowns.get(item, 0.0) - delta)
		visual.show()
		visual.scale = Vector2(0.025, 0.025)
		visual.texture = item.trinketSprite
		var angle := Time.get_ticks_msec() / 1000.0 + TAU * float(i) / maxf(1.0, trinkets.size())
		visual.position = Vector2(cos(angle), sin(angle)) * 48.0
		if item.effect in [Trinket.Effect.ORBITAL_SHOTS, Trinket.Effect.COPY_FIRE, Trinket.Effect.COPY_ICE, Trinket.Effect.COPY_LIGHTNING, Trinket.Effect.COPY_CURRENT]:
			if _trinket_cooldowns[item] <= 0.0:
				var targets := get_tree().get_nodes_in_group("Enemies")
				targets.sort_custom(func(a, b): return global_position.distance_squared_to(a.global_position) < global_position.distance_squared_to(b.global_position))
				if not targets.is_empty() and global_position.distance_to(targets[0].global_position) <= item.range:
					var direction := global_position.direction_to(targets[0].global_position)
					var proj = projectileBase.instantiate()
					proj.Spell = _trinket_spell(item)
					_configure_trinket_projectile(proj, item)
					proj.crit_chance = crit_chance
					proj.crit_power = crit_power
					get_parent().add_child(proj)
					proj.global_position = global_position
					proj.rotation = direction.angle()
					_trinket_cooldowns[item] = item.cooldown


func _trinket_spell(item: Trinket) -> Projectile:
	var source: Projectile = item.projectile
	match item.effect:
		Trinket.Effect.COPY_FIRE:
			source = _find_spell(0)
		Trinket.Effect.COPY_ICE:
			source = _find_spell(2)
		Trinket.Effect.COPY_LIGHTNING:
			source = _find_spell(1)
		Trinket.Effect.COPY_CURRENT:
			source = spellList[current_spell].spellProjectile if not spellList.is_empty() else item.projectile
	var cast := source.duplicate() if source != null else item.projectile
	if cast == null:
		return item.projectile
	var is_fire: bool = cast.element == Projectile.Element.FIRE or cast.splashRadius > 0.0
	var is_lightning: bool = cast.element == Projectile.Element.LIGHTNING or cast.chainTargets > 0
	var is_ice: bool = not is_fire and not is_lightning
	if is_fire and perks.has(&"nuke"):
		cast.projectileSpeed = roundi(cast.projectileSpeed * 0.6)
		cast.splashRadius *= 3.0
	if is_fire and perks.has(&"flamethrower"):
		cast.projectileSpeed = roundi(cast.projectileSpeed * (0.65 + 0.25 * perks.get(&"flame_range", 0)))
		cast.splashRadius = 0.0
	if is_lightning:
		cast.chainDamageFactor = minf(1.0, cast.chainDamageFactor + 0.1 * perks.get(&"conductor", 0))
	if is_ice and perks.has(&"crystal"):
		cast.projectileEffect = null
		cast.projectileSpeed = roundi(cast.projectileSpeed * 1.5)
	var target := Upgrade.SpellTarget.FIRE if is_fire else Upgrade.SpellTarget.LIGHTNING if is_lightning else Upgrade.SpellTarget.ICE
	cast.projectileSprite = spell_textures.get(target, spell_textures.get(Upgrade.SpellTarget.ALL, cast.projectileSprite))
	return cast


func _configure_trinket_projectile(proj, item: Trinket) -> void:
	var spell: Projectile = proj.Spell
	var is_fire: bool = spell.element == Projectile.Element.FIRE or spell.splashRadius > 0.0
	var is_lightning: bool = spell.element == Projectile.Element.LIGHTNING or spell.chainTargets > 0
	var factor := damage_multiplier()
	if is_fire and perks.has(&"nuke"):
		factor *= 2.0
	if perks.has(&"trinity") and not (is_fire and perks.has(&"flamethrower")):
		factor *= 0.67
	if is_fire and perks.has(&"flamethrower"):
		factor *= 0.15
	if is_lightning:
		factor *= pow(0.75, perks.get(&"overload", 0))
	proj.damage_factor = factor
	proj.bonus_chain = bonus_chain_targets + perks.get(&"overload", 0)
	proj.bonus_splash = bonus_splash_radius
	proj.stun_chance = 0.15 * perks.get(&"static_shock", 0) if is_lightning else 0.0
	proj.freeze_level = perks.get(&"deep_freeze", 0)
	proj.pierce = is_ice_spell(spell) and perks.has(&"crystal")
	proj.burn_damage = 4 * perks.get(&"napalm", 0) if is_fire else 0
	proj.ground_burn_duration = 2.5 if is_fire and perks.has(&"flame_scorch") else 0.0
	proj.fork_budget = {"left": 3 * perks.get(&"fork", 0) if is_lightning else 0}
	proj.homing = perks.has(&"brutal_motive")
	proj.random_homing = perks.has(&"collateral_damage")
	proj.source_player = self


func is_ice_spell(spell: Projectile) -> bool:
	return spell.element == Projectile.Element.ICE or (spell.splashRadius <= 0.0 and spell.chainTargets <= 0)


func _find_spell(kind: int) -> Projectile:
	for spell in spellList:
		var projectile := spell.spellProjectile
		if projectile == null:
			continue
		if kind == 0 and projectile.splashRadius > 0.0:
			return projectile
		if kind == 1 and projectile.chainTargets > 0:
			return projectile
		if kind == 2 and projectile.splashRadius <= 0.0 and projectile.chainTargets <= 0:
			return projectile
	return item_projectile_fallback(kind)


func item_projectile_fallback(kind: int) -> Projectile:
	match kind:
		0: return load("res://resources/projectiles/fireball.tres")
		1: return load("res://resources/projectiles/lightning_bolt.tres")
		_: return load("res://resources/projectiles/iceball.tres")
