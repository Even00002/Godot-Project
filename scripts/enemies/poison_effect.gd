# Titre: Empoisonnement
# Auteur: ClaudeAI

extends Node

const TICK := 1.0

var damage: int = 3
var ticks: int = 5

var _elapsed: float = 0.0


static func apply(enemy: Node, amount: int, duration: float) -> void:
	var effect := StatusEffect.new()
	effect.effect_name = "Poison"
	effect.kind = StatusEffect.Kind.POISON
	effect.eff_duration = duration
	effect.eff_value = amount
	effect.tick_damage = amount
	effect.tick_interval = TICK
	effect.tick_count = maxi(1, ceili(duration))
	effect.tint = Color(0.45, 0.85, 0.2)
	effect.apply(enemy, enemy.get_tree(), duration, amount)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed < TICK:
		return
	_elapsed -= TICK
	ticks -= 1
	var enemy := get_parent()
	if is_instance_valid(enemy) and enemy.current_health > 0:
		enemy.damage(damage, &"poison")
		HitFlash.flash([enemy.sprite], Color(0.45, 0.85, 0.2))
	if ticks <= 0:
		queue_free()
