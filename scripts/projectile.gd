# Titre: Projectile
# Auteur: Kayros Steelhand (Louan Baconnier)

extends Area2D

@onready var projSprite = $Sprite


@export var Spell: Projectile # The projectile resource.

var enemySpell = false # Is the projectile cast by the player or an enemy ?

const LIFETIME := 5.0
const SplashEffect := preload("res://scripts/splash_effect.gd")

var shooter: Node2D = null ## Ennemi qui a tiré (pour le renvoi).
var bonus_chain: int = 0 ## Bonus du joueur (upgrades).
var bonus_splash: float = 0.0
var damage_factor: float = 1.0
var stun_chance: float = 0.0
var freeze_level: int = 0

var _damage: float
var _chains: int = 0
var _hit: Array = []
var _target: Node2D = null
var _spent: bool = false


func _ready() -> void:
	if Spell.trailEnable:
		add_trail(Spell.trailParticles.instantiate())
	
	projSprite.texture = Spell.projectileSprite
	_damage = Spell.projectileDamage * damage_factor
	if Spell.chainTargets > 0:
		_chains = Spell.chainTargets + bonus_chain
	get_tree().create_timer(LIFETIME, false).timeout.connect(queue_free)


func _process(delta: float) -> void:
	var step: float = Spell.projectileSpeed * delta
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
			body.damage(Spell.projectileDamage) # Gère aussi la parade.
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
	elif Spell.splashRadius > 0.0 or Spell.projectileEffect != null:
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
	enemy.damage(roundi(_damage))
	if randf() < stun_chance:
		enemy.stun(1.0)
	_splash(enemy)
	call_deferred("proj_impact")
	
	_target = null
	if _chains > 0:
		_target = _find_next_target()
	if _target == null:
		_spent = true
		queue_free()
	else:
		_chains -= 1
		_damage *= Spell.chainDamageFactor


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
			enemy.damage(roundi(_damage * lerpf(1.0, Spell.splashMinFactor, dist / radius)))


func _find_next_target() -> Node2D:
	var best: Node2D = null
	var best_dist: float = Spell.chainRange
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		if enemy in _hit or enemy.current_health <= 0:
			continue
		var dist := global_position.distance_to(enemy.global_position)
		if dist <= best_dist:
			best = enemy
			best_dist = dist
	return best
