# Titre: Armoire du shop
# Auteur: ClaudeAI

extends Area2D

@export var prompt: String = "Personnaliser"


func _ready() -> void:
	add_to_group(&"ShopInteractable")


func interact() -> void:
	var world := get_tree().get_first_node_in_group(&"ShopWorld")
	world.open_wardrobe()
