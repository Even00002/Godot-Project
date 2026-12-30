# Titre: Livre des achievements
# Auteur: ClaudeAI

extends Area2D

@export var prompt: String = "Lire les achievements"


func _ready() -> void:
	add_to_group(&"ShopInteractable")


func interact() -> void:
	Achievements.return_to_shop = true
	get_tree().change_scene_to_file("res://scenes/ui/achievements_menu.tscn")
