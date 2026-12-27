class_name SlowedEffect
extends StatusEffect


const TINT := Color(0.6, 0.8, 1.0)


func apply_effect(target, tree, duration, value):
	target.speed_factor = value
	var visual = target.get_node("Visual")
	visual.modulate = TINT
	# Un nouveau gel relance la durée au lieu d'être coupé par l'ancien.
	var token: int = target.get_meta(&"slow_token", 0) + 1
	target.set_meta(&"slow_token", token)
	await tree.create_timer(duration, false).timeout
	if is_instance_valid(target) and target.get_meta(&"slow_token") == token:
		target.speed_factor = 1.0
		visual.modulate = Color.WHITE
