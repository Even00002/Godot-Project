class_name SlowedEffect
extends StatusEffect


func apply_effect(target, tree, duration, value):
	target.speed_factor = value
	await tree.create_timer(duration, false).timeout
	if target != null:
		target.speed_factor = 1.0
