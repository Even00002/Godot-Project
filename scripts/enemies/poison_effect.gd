# Titre: Empoisonnement
# Auteur: ClaudeAI

extends Node

const TICK := 1.0

var damage: int = 3
var ticks: int = 5

var _elapsed: float = 0.0


static func apply(enemy: Node, amount: int, duration: float) -> void:
	var poison = enemy.get_node_or_null("Poison")
	if poison == null:
		poison = load("res://scripts/enemies/poison_effect.gd").new()
		poison.name = "Poison"
		enemy.add_child(poison)
	poison.damage = amount
	poison.ticks = maxi(1, ceili(duration))
	poison._elapsed = 0.0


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
