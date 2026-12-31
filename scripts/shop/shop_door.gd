# Titre: Porte gamemode
# Auteur: ClaudeAI

extends Area2D

@export var prompt: String = "Choisir une partie"


func _ready() -> void:
	add_to_group(&"ShopInteractable")


func interact() -> void:
	if LANNetwork.network_active and not LANNetwork.is_host:
		return
	PauseManager.clear()
	get_tree().change_scene_to_file("res://scenes/ui/gamemode_menu.tscn")
