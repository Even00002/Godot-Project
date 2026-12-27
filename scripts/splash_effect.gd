# Titre: Effet de zone
# Auteur: ClaudeAI

## Cercle bref montrant la zone réelle des dégâts de zone.
extends Node2D

var radius: float = 45.0


func _ready() -> void:
	z_index = 4
	scale = Vector2(0.4, 0.4)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.08)
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, Color(1.0, 0.45, 0.05, 0.4))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(1.0, 0.75, 0.2), 2.0)
