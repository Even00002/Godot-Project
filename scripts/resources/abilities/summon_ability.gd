# Titre: Invocation
# Auteur: ClaudeAI

class_name SummonAbility
extends AttackAbility

@export var enemy: Enemy ## Which enemy is summoned.
@export var count: int = 3
@export var radius: float = 120.0 ## Distance from the boss.
@export var maxAlive: int = 8 ## No summon beyond this number of living minions.
@export var area: Rect2 = Rect2(40, 40, 1970, 1050) ## Keeps minions inside the map.


func _execute(boss, _iteration: int, _damage_multiplier: float) -> void:
	if enemy == null:
		return
	var main = boss.get_parent().get_parent()
	boss.minions = boss.minions.filter(func(m): return is_instance_valid(m))
	for i in count:
		if boss.minions.size() >= maxAlive:
			break
		var minion = main.packed_enemy.instantiate()
		# Même difficulté que les ennemis de la vague.
		minion.enemyRes = main._make_enemy(enemy, maxi(1, main.current_wave_idx))
		minion.player = boss.player
		boss.get_parent().add_child(minion)
		var pos: Vector2 = boss.global_position + Vector2.from_angle(TAU * i / count) * radius
		minion.global_position = pos.clamp(area.position, area.end)
		boss.minions.append(minion)
