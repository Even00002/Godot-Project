class_name SlowedEffect
extends StatusEffect


const TINT := Color(0.6, 0.8, 1.0)


func apply_effect(target, tree, duration, value):
	tint = TINT
	kind = StatusEffect.Kind.SLOWED
	await apply(target, tree, duration, value)
