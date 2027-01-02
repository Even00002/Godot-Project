# Titre: Météore
# Auteur: ClaudeAI

## Réutilise le marqueur au sol : impact quand le cercle est rempli.
extends "res://scripts/enemies/attack_marker.gd"

signal impacted

var windup: float = 1.0
var damage: int = 20
var player
var decal_texture: Texture2D
var decal_duration: float = 2.0
var decal_scale: float = 0.12


func _ready() -> void:
	z_index = 3
	var tween := create_tween()
	tween.tween_property(self, "progress", 1.0, windup)
	tween.tween_callback(_impact)


func _impact() -> void:
	impacted.emit()
	_drop_decal()
	if is_instance_valid(player):
		var body: CollisionShape2D = player.get_node("Collider")
		if touches(body.global_position, body.shape.radius):
			player.damage(damage)
	var effect := preload("res://scripts/splash_effect.gd").new()
	effect.radius = radius
	get_parent().add_child(effect)
	effect.global_position = global_position
	queue_free()


func _drop_decal() -> void:
	if decal_texture == null:
		return
	var decal := Sprite2D.new()
	decal.texture = decal_texture
	decal.scale = Vector2(decal_scale, decal_scale)
	decal.rotation = randf_range(-PI, PI)
	decal.z_index = -3
	decal.modulate = Color(1.0, 1.0, 1.0, 0.45)
	get_parent().add_child(decal)
	decal.global_position = global_position
	get_tree().create_timer(decal_duration, false).timeout.connect(decal.queue_free)
