# Titre: Salve de projectiles
# Auteur: ClaudeAI

class_name VolleyAbility
extends AttackAbility

@export var projectile: Projectile
@export var count: int = 8
@export_range(0, 360) var spread: float = 360.0
@export var anglePerRepeat: float = 15.0
@export var aimAtPlayer: bool = true


func _execute(boss, iteration: int, damage_multiplier: float) -> void:
	if projectile == null:
		return
	var shot: Projectile = projectile.duplicate()
	shot.projectileDamage = roundi(shot.projectileDamage * damage_multiplier)
	var base: float = deg_to_rad(anglePerRepeat * iteration)
	if aimAtPlayer:
		base += boss.global_position.angle_to_point(boss.player.global_position)
	var full := is_equal_approx(spread, 360.0)
	var step := deg_to_rad(spread) / maxi(1, count if full else count - 1)
	for i in count:
		boss.shoot(shot, base + step * i - (0.0 if full else deg_to_rad(spread) / 2.0))
