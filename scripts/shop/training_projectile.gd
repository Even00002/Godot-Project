# Titre: Objet lanceur d entrainement
# Auteur: ClaudeAI

extends Area2D

@export var prompt: String = "Lancer un projectile"


func _ready() -> void:
	add_to_group(&"Interactables")


func can_interact(player: Node2D) -> bool:
	return global_position.distance_to(player.global_position) <= 90.0


func interact(player: Node) -> void:
	var proj = preload("res://scenes/projectiles/projectile_scene.tscn").instantiate()
	proj.Spell = load("res://resources/projectiles/fireball.tres")
	proj.source_player = player
	get_parent().add_child(proj)
	proj.global_position = global_position
	proj.rotation = global_position.direction_to(player._aim_point()).angle()
