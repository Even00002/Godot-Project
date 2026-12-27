# Titre: Player
# Auteur: Kayros Steelhand (Louan Baconnier)

extends CharacterBody2D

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

# Defines scene paths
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
	set_weapon()
	current_dash = max_dash
	dashReloadTimer.wait_time = dash_reload
	animNode.animation_finished.connect(_on_anim_finished)


func _physics_process(delta: float) -> void:
	var direction := Input.get_vector("move_west", "move_east", "move_north", "move_south")
	
	if is_dashing:
		_dash_timer -= delta
		velocity = _dash_dir * dash_speed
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
	
	look_at(get_global_mouse_position())
	anims()
	_inputs(direction)


func _inputs(move_dir: Vector2) -> void:
	if Input.is_action_just_pressed("dash"):
		if current_dash > 0 and not is_dashing:
			start_dash(move_dir)

	if Input.is_action_just_pressed("melee_attack"):
		if can_melee:
			_play_weapon_sound(weapon.soundMiss)
			punch()
	
	if Input.is_action_just_pressed("parry") and can_parry:
		parry()
	
	if Input.is_action_just_pressed("next_spell"):
		if not current_spell >= int(len(spellList) - 1):
			current_spell += 1
		else:
			current_spell = 0
		print(current_spell)
	
	if Input.is_action_just_pressed("previous_spell"):
		if not current_spell <= 0:
			current_spell -= 1
		else:
			current_spell = int(len(spellList) - 1)
		print(current_spell)
	
	if Input.is_action_just_pressed("spell_attack"):
		if can_cast_spell:
			cast_projectile(spellList[current_spell])


func start_dash(move_dir: Vector2) -> void:
	current_dash -= 1
	is_dashing = true
	_dash_timer = dash_duration
	can_be_hurt = false
	
	# Dash in movement direction, or toward mouse if standing still
	if move_dir != Vector2.ZERO:
		_dash_dir = move_dir.normalized()
	else:
		_dash_dir = (get_global_mouse_position() - global_position).normalized()
	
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
			target_hit.damage(melee_damage + weapon.damageBonus) # Apply the damage to the nearest target.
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
	can_be_hurt = false
	hurtCooldown.start()
	return true


func select_random_upgrade():
	pass


# Ranged attack.
func cast_projectile(spell):
	if current_mana >= spell.projectileCost: # Verify mana cost.
		current_mana -= spell.projectileCost
		spellCooldown.start()
		can_cast_spell = false
		
		var proj = projectileBase.instantiate() # Instantiate a new projectile scene with the current loaded spell.
		proj.Spell = spell
		proj.bonus_chain = bonus_chain_targets
		proj.bonus_splash = bonus_splash_radius
		get_parent().add_child(proj)
		proj.global_transform = global_transform
		proj.global_position = spellSpawn.global_position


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
