# Titre: Sortie du shop
# Auteur: ClaudeAI

extends Area2D

@export var prompt: String = "Retour au menu"


func _ready() -> void:
	add_to_group(&"ShopInteractable")


func interact() -> void:
	if LANNetwork.network_active:
		LANNetwork.disconnect_network()
	PauseManager.clear()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
