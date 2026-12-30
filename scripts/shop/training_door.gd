# Titre: Porte d entrainement
# Auteur: ClaudeAI

extends Area2D

@export var prompt: String = "Entrer dans la salle d'entraînement"


func _ready() -> void:
	add_to_group(&"ShopInteractable")


func interact() -> void:
	var world := get_tree().get_first_node_in_group(&"ShopWorld")
	if world != null:
		world.enter_training()
	else:
		get_tree().change_scene_to_file("res://scenes/shop/training_room.tscn")
