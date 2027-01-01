# Titre: Table a des
# Auteur: ClaudeAI

extends Area2D

@export var dialogue_pool: DialoguePool
@export var prompt: String = "Jouer 5 coins"


func _ready() -> void:
	add_to_group(&"ShopInteractable")


func interact() -> void:
	if Profile.coins < 5:
		get_tree().get_first_node_in_group(&"ShopWorld")._announce("Not enough coins.")
		return
	Profile.coins -= 5
	if dialogue_pool != null:
		var active_dialogues := dialogue_pool.get_active_dialogues()
		if not active_dialogues.is_empty():
			DialogueManager.show_dialogue(active_dialogues.pick_random(), "Dice Dealer")
	var win := randf() < 0.5
	if win:
		Profile.coins += 10
	Profile.save()
	get_tree().get_first_node_in_group(&"ShopWorld")._announce("WIN! +10 coins" if win else "LOSE! No reward")
