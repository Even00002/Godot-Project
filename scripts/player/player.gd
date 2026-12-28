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
@export var spellList: Array[Projectile]
var current_spell = 0
var bonus_chain_targets: int = 0 ## Upgrades : cibles de rebond en plus.
var bonus_splash_radius: float = 0.0 ## Upgrades : rayon de zone en plus.

const BOSS_RARE_BOOST := 3.0
const ParryEffect := preload("res://scripts/player/parry_effect.gd")
const PARRY_SOUND := preload("res://assets/sound/parry_0.mp3")

var is_parrying: bool = false
var parry_reflects: bool = false ## Upgrade : la parade renvoie les projectiles.
var can_parry: bool = true
var _rewards: Array = [] ## Récompenses en attente : niveaux et armes.
var _reward_open: bool = false

var perks: Dictionary = {} ## perk -> nombre de fois pris.
var spell_textures: Dictionary = {} ## Upgrade.SpellTarget -> texture.
var thorns: int = 0 ## Dégâts renvoyés aux attaquants de mêlée.
var _ghost_delay: float = 0.0

const AUTO_AIM_RANGE := 500.0
var touch_actions: Dictionary = {} ## Boutons tactiles : action -> true si maintenue, false pour un seul appui.
var touch_aim: Vector2 = Vector2.ZERO ## Direction visée au doigt (ZERO : visée automatique).

# Defines variables
@export var movement_speed = 100.0
@export var melee_damage = 10.0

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

@onready var upgrade_menu = get_parent().get_node("UpgradeMenu")


# Defines utils local variables
var current_level: int = 0
var xp: int = 0
var xp_to_next_level: int = 10

var can_cast_spell: bool = true
var can_melee: bool = true
var can_be_hurt: bool = true
var is_attacking: bool = false # <--- AJOUT : suit l'état de l'animation d'attaque


func _ready() -> void:
	# Vue de dessus : sans sol, on ne reste plus "accroché" aux ennemis.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	set_weapon()
	Profile.apply_to($Visual)
	for hand in [$Visual/LFist, $Visual/RFist]:
		if hand.texture == hand_sprite:
			hand.self_modulate = Profile.skin
	current_dash = max_dash
	dashReloadTimer.wait_time = dash_reload
	animNode.animation_finished.connect(_on_anim_finished)


func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("move_west", "move_east", "move_north", "move_south")
	
	if is_dashing:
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
	
	look_at(_aim_point())
	anims()
	_inputs(direction)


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
	if _just_pressed("dash"):
		if current_dash > 0 and not is_dashing:
			start_dash(move_dir)

	if _just_pressed("melee_attack"):
		if can_melee:
			_play_weapon_sound(weapon.soundMiss)
			punch()
	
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
	
	if _just_pressed("spell_attack"):
		if can_cast_spell:
			cast_projectile(spellList[current_spell])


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
	$Visual.modulate = Color(1.0, 0.95, 0.5)
	get_tree().create_timer(weapon.parryCooldown, false).timeout.connect(func(): can_parry = true)
	await get_tree().create_timer(weapon.parryWindow, false).timeout
	is_parrying = false
	$Visual.modulate = Color.WHITE


func _parry_feedback() -> void:
	var effect := ParryEffect.new()
	get_parent().add_child(effect)
	effect.global_position = spellSpawn.global_position # Devant le joueur.
	effect.play($PlayerCam)


func set_weapon():
	if weapon.weaponLSprite != null:
		$Visual/LFist.set_texture(weapon.weaponLSprite)
	else:
		$Visual/LFist.set_texture(hand_sprite)
	if weapon.weaponRSprite != null:
		$Visual/RFist.set_texture(weapon.weaponRSprite)
	else:
		$Visual/RFist.set_texture(hand_sprite)
	for hand in [$Visual/LFist, $Visual/RFist]:
		hand.self_modulate = Profile.skin if hand.texture == hand_sprite else Color.WHITE
	meleeCooldown.set_wait_time(weapon.attackSpeed)
	meleeZone.get_child(0).set_shape(weapon.damageZone)
	meleeZone.get_child(0).position = weapon.zoneOffset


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
	animNode.play(weapon.weaponAnim)
	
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
			target_hit.damage(roundi((melee_damage + weapon.damageBonus) * damage_multiplier())) # Apply the damage to the nearest target.
			_play_weapon_sound(weapon.soundHit)
		print(target_hit)


# <--- AJOUT : déverrouille les animations une fois l'attaque terminée
# Note : si $Anim est un AnimatedSprite2D, retire "anim_name: StringName" des paramètres
func _on_anim_finished(anim_name: StringName = &"") -> void:
	if anim_name == weapon.weaponAnim or anim_name == &"":
		is_attacking = false


# Handles player levels
func level_up(rare_boost: float = 1.0):
	current_level += 1
	xp_to_next_level = 10 + (current_level * 2)
	print("LEVEL UP")
	_rewards.append({"boost": rare_boost})
	_next_reward.call_deferred()


## Un boss donne toujours un niveau (upgrades rares favorisées) et son arme.
func boss_reward(boss: Boss) -> void:
	level_up(BOSS_RARE_BOOST)
	if boss.bossDrop != null and boss.bossDrop != weapon:
		_rewards.append({"weapon": boss.bossDrop})


## Affiche les récompenses une par une.
func _next_reward() -> void:
	if _reward_open or _rewards.is_empty():
		return
	var reward: Dictionary = _rewards.pop_front()
	if reward.has("weapon"):
		var menu := preload("res://scripts/ui/weapon_drop_menu.gd").new()
		get_parent().add_child(menu)
		_reward_open = true
		menu.decided.connect(_on_weapon_decided.bind(reward.weapon))
		menu.open(weapon, reward.weapon)
		return
	var choices := upgrade_pool.roll(upgrade_choice_count, taken_upgrades, reward.boost)
	if choices.is_empty():
		_next_reward()
		return
	_reward_open = true
	upgrade_menu.open(choices)


func _on_weapon_decided(equip: bool, found: Weapon) -> void:
	if equip:
		weapon = found
		is_attacking = false
		set_weapon()
	_reward_open = false
	_next_reward.call_deferred()


func can_reflect() -> bool:
	return parry_reflects and is_parrying and can_be_hurt


## Renvoie true si les dégâts ont été subis.
func damage(amount: int) -> bool:
	if not can_be_hurt:
		return false
	if is_parrying:
		weaponSfx.stream = PARRY_SOUND if weapon.soundParry.is_empty() else weapon.soundParry.pick_random()
		weaponSfx.play()
		_parry_feedback()
		return false
	current_health -= amount
	check_health()
	can_be_hurt = false
	hurtCooldown.start()
	return true


func check_health():
	if current_health <= 0:
		game_over()


func select_random_upgrade():
	pass


# Ranged attack.
func cast_projectile(spell: Projectile):
	var cast: Projectile = spell.duplicate() # Les upgrades ne touchent pas au .tres.
	var is_fire := cast.splashRadius > 0.0
	var is_lightning := cast.chainTargets > 0
	var element := Upgrade.SpellTarget.FIRE if is_fire else Upgrade.SpellTarget.LIGHTNING if is_lightning else Upgrade.SpellTarget.ICE
	cast.projectileSprite = spell_textures.get(element, spell_textures.get(Upgrade.SpellTarget.ALL, cast.projectileSprite))
	var angles: Array = [0.0]
	var damage_factor := damage_multiplier()
	
	if perks.has(&"trinity"):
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
	
	var is_ice := not is_fire and not is_lightning
	var crystal := is_ice and perks.has(&"crystal")
	if crystal:
		cast.projectileEffect = null # Plus de ralentissement, mais traverse les ennemis.
		cast.projectileSpeed = roundi(cast.projectileSpeed * 1.5)
	
	if current_mana < cast.projectileCost: # Verify mana cost.
		return
	current_mana -= cast.projectileCost
	spellCooldown.start()
	can_cast_spell = false
	
	for angle in angles:
		var proj = projectileBase.instantiate()
		proj.Spell = cast
		proj.bonus_chain = bonus_chain_targets + perks.get(&"overload", 0)
		proj.bonus_splash = bonus_splash_radius
		proj.damage_factor = damage_factor
		proj.stun_chance = 0.15 * perks.get(&"static_shock", 0) if is_lightning else 0.0
		proj.freeze_level = perks.get(&"deep_freeze", 0)
		proj.pierce = crystal
		proj.burn_damage = 4 * perks.get(&"napalm", 0) if is_fire else 0
		proj.fork_budget = {"left": 3 * perks.get(&"fork", 0) if is_lightning else 0}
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


var _run_ended: bool = false

func game_over():
	if _run_ended:
		return
	_run_ended = true
	Profile.reward(get_parent().current_wave_idx - 1) # La vague en cours ne compte pas.
	get_tree().change_scene_to_packed(gameover_scene)


## Bonus de dégâts conditionnels.
func damage_multiplier() -> float:
	var bonus := 1.0
	if current_health <= max_health * 0.2:
		bonus += 0.5 * perks.get(&"last_stand", 0)
	if velocity.length() < 1.0:
		bonus += 0.25 * perks.get(&"focus", 0)
	return bonus


func on_kill() -> void:
	current_health = minf(max_health, current_health + 2.0 * perks.get(&"blood_thirst", 0))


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
	if upgrade.projectileTexture != null:
		if upgrade.projectileTarget == Upgrade.SpellTarget.ALL:
			spell_textures.clear()
		spell_textures[upgrade.projectileTarget] = upgrade.projectileTexture
	if upgrade.isAdvanced:
		upgrade._apply_effect(self)
	taken_upgrades[upgrade] = taken_upgrades.get(upgrade, 0) + 1
	_reward_open = false
	_next_reward.call_deferred()
	
	# Sync reload timer if dash_reload or max_dash was modified by an upgrade
	dashReloadTimer.wait_time = dash_reload
	if current_dash < max_dash and dashReloadTimer.is_stopped():
		dashReloadTimer.start(dash_reload)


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
