# Titre: Salle d entrainement
# Auteur: ClaudeAI

extends Node2D


func _ready() -> void:
	var player := get_node_or_null("PlayerChar")
	if player != null:
		player.add_to_group(&"TrainingPlayer")
