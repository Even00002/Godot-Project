# Titre: Mannequin d entrainement
# Auteur: ClaudeAI

extends CharacterBody2D

var current_health := 1000
var sprite: Sprite2D


func _ready() -> void:
	add_to_group(&"Enemies")
	sprite = $Visual/Sprite


func damage(amount: int, _element: StringName = &"physical", _critical := false, _source: Node2D = null) -> void:
	current_health -= amount
	if current_health <= 0:
		current_health = 1000


func stun(_duration: float) -> void:
	pass
