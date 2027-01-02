# Titre: Brûlure
# Auteur: ClaudeAI

## Dégâts continus. Enfant de l'ennemi : disparaît avec lui, se met en pause avec le jeu.
extends Node

const TICK := 0.5
const TICKS := 6

var damage: int = 4
var _left: int = TICKS
var _time: float = 0.0


static func apply(enemy: Node, amount: int) -> void:
	var effect := StatusEffect.new()
	effect.effect_name = "Burn"
	effect.kind = StatusEffect.Kind.BURN
	effect.eff_duration = TICK * TICKS
	effect.eff_value = amount
	effect.tick_damage = amount
	effect.tick_interval = TICK
	effect.tick_count = TICKS
	effect.tint = Color(1.0, 0.35, 0.1)
	effect.apply(enemy, enemy.get_tree(), effect.eff_duration, amount)


func _physics_process(delta: float) -> void:
	_time += delta
	if _time < TICK:
		return
	_time -= TICK
	_left -= 1
	var enemy = get_parent()
	enemy.damage(damage)
	var sprites: Array = [enemy.sprite]
	if "parts" in enemy:
		sprites += enemy.parts.get_children()
	HitFlash.flash(sprites, Color(1.0, 0.5, 0.0))
	if _left <= 0:
		queue_free()
