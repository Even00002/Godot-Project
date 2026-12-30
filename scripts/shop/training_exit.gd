# Titre: Sortie d entrainement
# Auteur: ClaudeAI

extends Area2D

@export var prompt: String = "Retourner au shop"


func _ready() -> void:
	add_to_group(&"Interactables")


func can_interact(_player: Node) -> bool:
	return true


func interact(_player: Node) -> void:
	var world := get_tree().get_first_node_in_group(&"ShopWorld")
	if world != null:
		world.leave_training()
	else:
		get_tree().change_scene_to_file("res://scenes/ui/shop_menu.tscn")
