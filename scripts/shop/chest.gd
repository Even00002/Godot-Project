# Titre: Coffre du shop
# Auteur: ClaudeAI

extends StaticBody2D

@export var crate_index: int = 0
@export var prompt: String = "Ouvrir le coffre"

var opened := false


func _ready() -> void:
	add_to_group(&"ShopInteractable")


func interact() -> void:
	if opened:
		return
	opened = true
	var crate = Profile.CRATES[crate_index]
	var item := Profile.open_crate(crate)
	var world := get_tree().get_first_node_in_group(&"ShopWorld")
	if item != null:
		opened = true
		world._announce("Unlocked: " + item.displayName)
	else:
		world._announce("Not enough coins or no loot left.")
