# Titre: Ressource NPC
# Auteur: ClaudeAI

class_name NPCData
extends Resource

@export var npcName: String
@export var sprite: Texture2D
@export var dialogueSprite: Texture2D
@export var dialoguePool: DialoguePool
@export var quest_faction: StringName
@export var endgame_merchant: bool = false
@export var endgame_pool: EndgameUpgradePool
