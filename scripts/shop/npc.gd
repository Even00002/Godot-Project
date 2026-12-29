# Titre: NPC du shop
# Auteur: ClaudeAI

extends Area2D

@export var npc_name: String = "NPC"
@export var dialogue_pool: DialoguePool
@export var prompt: String = "Parler"


func _ready() -> void:
	add_to_group(&"ShopInteractable")


func interact() -> void:
	if dialogue_pool == null or dialogue_pool.dialogues.is_empty():
		return
	var dialogue: Dialogue = dialogue_pool.dialogues.pick_random()
	DialogueManager.show_dialogue(dialogue)
