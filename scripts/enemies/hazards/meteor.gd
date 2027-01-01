# Titre: Météore
# Auteur: ClaudeAI

## Réutilise le marqueur au sol : impact quand le cercle est rempli.
extends "res://scripts/enemies/attack_marker.gd"

signal impacted

var windup: float = 1.0
var damage: int = 20
var player


func _ready() -> void:
	z_index = 3
	var tween := create_tween()
	tween.tween_property(self, "progress", 1.0, windup)
	tween.tween_callback(_impact)


func _impact() -> void:
	impacted.emit()
	if is_instance_valid(player):
		var body: CollisionShape2D = player.get_node("Collider")
		if touches(body.global_position, body.shape.radius):
			player.damage(damage)
	var effect := preload("res://scripts/splash_effect.gd").new()
	effect.radius = radius
	get_parent().add_child(effect)
	effect.global_position = global_position
	queue_free()
