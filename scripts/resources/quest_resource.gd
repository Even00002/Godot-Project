# Titre: Quest
# Auteur: ClaudeAI

class_name QuestData
extends Resource

enum Type { SURVIVE_WAVES, SURVIVE_CUSTOM, KILL_ENEMY }

@export var title: String
@export var description: String
@export var faction: StringName
@export var quest_type: Type
@export var target_count: int = 1
@export var enemy_name: String
@export var custom_property: StringName
@export var custom_value: float
@export var standing_required: int = 0
@export var reward_standing: int = 10
@export var reward_coins: int = 25
@export var reward_cosmetic: StringName
