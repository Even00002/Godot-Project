# Titre: Training Dummy
# Auteur: Kayros Steelhand (Louan Baconnier)

extends CharacterBody2D

var current_health := 1000
var speed_factor := 0.0
var sprite: Sprite2D


func _ready() -> void:
	add_to_group(&"Enemies")
	sprite = $Visual/Sprite


func damage(amount: int, _element: StringName = &"physical", _critical := false, _source: Node2D = null, _another_setting = null) -> void:
	current_health -= amount
	HitFlash.flash([sprite])
	if current_health <= 0:
		current_health = 1000


func stun(_duration: float) -> void:
	pass
