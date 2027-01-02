# Titre: NPC du shop
# Auteur: ClaudeAI

extends Area2D

@export var npc_name: String = "NPC"
@export var dialogue_pool: DialoguePool
@export var npc_resource: NPCData
@export var prompt: String = "Parler"


func _ready() -> void:
	add_to_group(&"ShopInteractable")
	if npc_resource != null:
		npc_name = npc_resource.npcName
		dialogue_pool = npc_resource.dialoguePool
		$Visual.texture = npc_resource.sprite


func interact() -> void:
	if npc_resource != null and npc_resource.endgame_merchant:
		var menu := preload("res://scenes/ui/endgame_merchant_menu.tscn").instantiate()
		get_tree().current_scene.add_child(menu)
		menu.open(npc_resource.endgame_pool)
		return
	if npc_resource != null and not String(npc_resource.quest_faction).is_empty():
		var menu := preload("res://scenes/ui/quest_menu.tscn").instantiate()
		get_tree().current_scene.add_child(menu)
		menu.open(npc_resource.quest_faction)
		return
	if dialogue_pool == null:
		return
	var active_dialogues := dialogue_pool.get_active_dialogues()
	if active_dialogues.is_empty():
		return
	var dialogue: Dialogue = active_dialogues.pick_random()
	DialogueManager.show_dialogue(dialogue, npc_name, npc_resource.dialogueSprite if npc_resource != null else null)
