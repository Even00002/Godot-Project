# Titre: Projectile
# Auteur: Kayros Steelhand (Louan Baconnier)

extends Area2D

@onready var projSprite = $Sprite
@onready var _light: PointLight2D = $Light


@export var Spell: Projectile # The projectile resource.

var enemySpell = false # Is the projectile cast by the player or an enemy ?

const LIFETIME := 5.0
const Burn := preload("res://scripts/enemies/burn_effect.gd")
const Poison := preload("res://scripts/enemies/poison_effect.gd")
const GROUND_FIRE_SCRIPT := preload("res://scripts/effects/ground_fire.gd")
const SplashEffect := preload("res://scripts/splash_effect.gd")

var shooter: Node2D = null ## Ennemi qui a tiré (pour le renvoi).
var bonus_chain: int = 0 ## Bonus du joueur (upgrades).
var bonus_splash: float = 0.0
var damage_factor: float = 1.0
var stun_chance: float = 0.0
var freeze_level: int = 0
var pierce: bool = false
var burn_damage: int = 0
var ground_burn_duration: float = 0.0
var fork_budget: Dictionary = {"left": 0} ## Partagé entre le projectile et ses copies.

var _damage: float
var _chains: int = 0
var _hit: Array = []
var _target: Node2D = null
var _spent: bool = false
var homing := false
var random_homing := false
var homing_elapsed := 0.0
const HOMING_DELAY := 0.35
const HOMING_SPEED_FACTOR := 0.35
var crit_chance: float = 0.0
var crit_power: float = 1.5
var poison_damage: int = 0
var poison_duration: float = 0.0
var source_player: Node = null
var parry_stuns_boss := false
var parry_stun_duration := 0.5
var player_movement_stun := 0.0
var player_knockback := 0.0


func _ready() -> void:
	_light.texture = preload("res://assets/textures/utils/light.png")
	_light.energy = 0.45
	_light.texture_scale = 0.35
	if Spell.trailEnable:
		add_trail(Spell.trailParticles.instantiate())
	
	projSprite.texture = Spell.projectileSprite
	projSprite.scale *= Spell.texture_scale
	_damage = Spell.projectileDamage * damage_factor
	if Spell.chainTargets > 0:
		_chains = Spell.chainTargets + bonus_chain
	get_tree().create_timer(LIFETIME, false).timeout.connect(queue_free)


func _process(delta: float) -> void:
	var step: float = Spell.projectileSpeed * delta * (HOMING_SPEED_FACTOR if homing else 1.0)
	homing_elapsed += delta
	if homing and homing_elapsed >= HOMING_DELAY and _target == null:
		_target = _find_random_enemy() if random_homing else _find_nearest_enemy()
	if homing and _target != null and is_instance_valid(_target):
		if not _target.is_in_group("Enemies"):
			_target = null
	if _target != null and is_instance_valid(_target) and _target in _hit:
		_target = _find_next_target() # Une copie l'a déjà touché.
		if _target == null:
			queue_free()
			return
	if _target != null:
		if not is_instance_valid(_target):
			queue_free()
			return
		look_at(_target.global_position)
		if global_position.distance_to(_target.global_position) <= maxf(step, 20.0):
			_hit_enemy(_target)
			return
	position += transform.x * step


func proj_impact():
	if Spell.splashRadius >= 90.0:
		Cinematic.shake(7.0, 0.28)
		Cinematic.freeze_frame()
	if Spell.projectileEffect != null:
		var impact = Spell.projectileEffect.instantiate()
		get_parent().add_child(impact)
		impact.global_position = global_position
		if freeze_level > 0 and "effect" in impact:
			impact.effect = impact.effect.duplicate()
			impact.effect.eff_value *= pow(0.7, freeze_level)
			impact.effect.eff_duration += freeze_level
		impact.explode()


# Add a trail of particle behind the projectile.
func add_trail(trail):
	add_child(trail)
	trail.global_position = global_position


func _on_body_hit(body: Node2D) -> void:
	if _spent:
		return
	if enemySpell:
		if body.is_in_group("Player"):
			var reflected: bool = body.can_reflect()
			var damaged: bool = body.damage(Spell.projectileDamage) # Gère aussi la parade.
			if body.last_damage_parried and parry_stuns_boss and is_instance_valid(shooter):
				shooter.stun(parry_stun_duration)
			if damaged:
				var away := shooter.global_position.direction_to(body.global_position) if is_instance_valid(shooter) else global_position.direction_to(body.global_position)
				body.apply_movement_hit(player_movement_stun, away, player_knockback)
			elif body.last_damage_parried:
				var away := shooter.global_position.direction_to(body.global_position) if is_instance_valid(shooter) else global_position.direction_to(body.global_position)
				body.apply_movement_hit(player_movement_stun, away, player_knockback)
			if reflected:
				_reflect()
			else:
				_spent = true
				queue_free()
		return
	
	if body.is_in_group("Player"):
		return
	if body.is_in_group("Enemies"):
		# Pendant un rebond, seule la cible visée compte.
		if _target == null or body == _target:
			_hit_enemy(body)
	elif pierce or Spell.splashRadius > 0.0 or Spell.projectileEffect != null:
		_spent = true # Obstacle : le sort explose dessus.
		_splash(null)
		call_deferred("proj_impact")
		queue_free()


## Renvoie le projectile vers le tireur, ou en sens inverse s'il est mort.
func _reflect() -> void:
	enemySpell = false
	if is_instance_valid(shooter):
		look_at(shooter.global_position)
	else:
		rotation += PI


func _hit_enemy(enemy: Node2D) -> void:
	if _spent or enemy in _hit:
		return
	_hit.append(enemy)
	var crit := randf() < crit_chance
	enemy.damage(roundi(_damage * (crit_power if crit else 1.0)), _element_name(), false, source_player)
	if crit:
		HitFlash.flash([enemy.sprite], Color.RED)
	if Spell.element == Projectile.Element.DARK and enemy.current_health <= 0 and is_instance_valid(source_player):
		source_player.dark_orb_bonus = source_player.dark_orb_bonus + 0.01
		if randf() < 0.08:
			source_player.damage(randi_range(1, 4))
	_apply_poison(enemy)
	if ground_burn_duration > 0.0:
		var ground_fire := GROUND_FIRE_SCRIPT.new()
		ground_fire.duration = ground_burn_duration
		get_parent().add_child(ground_fire)
		ground_fire.global_position = enemy.global_position
	if randf() < stun_chance:
		enemy.stun(1.0)
	_ignite(enemy)
	_splash(enemy)
	call_deferred("proj_impact")
	if pierce:
		return
	
	_target = null
	if _chains > 0:
		_target = _find_next_target()
	if _target == null:
		_spent = true
		queue_free()
	else:
		_chains -= 1
		_damage *= Spell.chainDamageFactor
		if fork_budget.left > 0:
			_fork.call_deferred()


func _element_name() -> StringName:
	match Spell.element:
		Projectile.Element.FIRE: return &"fire"
		Projectile.Element.ICE: return &"ice"
		Projectile.Element.LIGHTNING: return &"lightning"
		Projectile.Element.DARK: return &"dark"
		Projectile.Element.POISON: return &"poison"
		_: return &"physical"


func _find_nearest_enemy() -> Node2D:
	var targets := get_tree().get_nodes_in_group("Enemies")
	targets.sort_custom(func(a, b): return global_position.distance_squared_to(a.global_position) < global_position.distance_squared_to(b.global_position))
	return targets[0] if not targets.is_empty() else null


func _find_random_enemy() -> Node2D:
	var targets := get_tree().get_nodes_in_group("Enemies")
	return targets.pick_random() if not targets.is_empty() else null


func _apply_poison(enemy: Node2D) -> void:
	var damage := poison_damage if poison_damage > 0 else Spell.poisonDamagePerTick
	var duration := poison_duration if poison_duration > 0.0 else Spell.poisonDuration
	if damage <= 0 or duration <= 0.0:
		return
	Poison.apply(enemy, damage, duration)


func _ignite(enemy: Node2D) -> void:
	if burn_damage > 0:
		Burn.apply(enemy, burn_damage)


## Crée une copie qui part vers une autre cible (limité par fork_budget).
func _fork() -> void:
	if fork_budget.left <= 0:
		return
	var other := _find_next_target(_target)
	if other == null:
		return
	fork_budget.left -= 1
	var copy = load(scene_file_path).instantiate()
	for property in ["Spell", "stun_chance", "bonus_splash", "fork_budget", "crit_chance", "crit_power"]:
		copy.set(property, get(property))
	get_parent().add_child(copy)
	copy.global_transform = global_transform
	copy._damage = _damage
	copy._chains = _chains
	copy._hit = _hit
	copy._target = other


func _splash(direct: Node2D) -> void:
	if Spell.splashRadius <= 0.0:
		return
	var radius: float = Spell.splashRadius + bonus_splash
	var center: Vector2 = direct.global_position if direct != null else global_position
	var effect := SplashEffect.new()
	effect.radius = radius
	get_parent().add_child.call_deferred(effect)
	effect.position = center
	
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		# Distance jusqu'au bord de l'ennemi, pas jusqu'à son centre.
		var body_radius: float = enemy.get_node("Col").shape.radius
		var dist := maxf(0.0, center.distance_to(enemy.global_position) - body_radius)
		if enemy != direct and dist <= radius:
			enemy.damage(roundi(_damage * lerpf(1.0, Spell.splashMinFactor, dist / radius)), _element_name(), false, source_player)
			_ignite(enemy)


func _find_next_target(excluded: Node2D = null) -> Node2D:
	var best: Node2D = null
	var best_dist: float = Spell.chainRange
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		if enemy == excluded or enemy in _hit or enemy.current_health <= 0:
			continue
		var dist := global_position.distance_to(enemy.global_position)
		if dist <= best_dist:
			best = enemy
			best_dist = dist
	return best
