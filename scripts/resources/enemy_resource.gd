# Titre: Ressource Enemy
# Auteur: Kayros Steelhand (Louan Baconnier)

class_name Enemy
extends Resource

enum AI_types {
	RUSH,
	KEEP_RANGE
}

@export var enemyName: String ## The enemy name.
@export_range(1, 12) var enemyTier: int ## The enemy tier. 1-2 are basic enemies, 4 are sub-bosses and very strong enemies, 5 are the starter bosses, 6-11 are bosses, 12 is a very strong, endgame boss.
@export var enemyXp: int ## The amount of xp dropped by the enemy.
@export var enemyCoinMin: int ## The min amount of coins dropped by the enemy.
@export var enemyCoinMax: int ## The max amount of coins dropped by the enemy.
@export_range(0, 100) var ichorMin: int = 0 ## Ichor dropped on death.
@export_range(0, 100) var ichorMax: int = 0
@export_range(0.0, 100.0, 0.1) var spawnWeight: float = 1.0 ## Relative chance when selecting this enemy from a pool.
@export var event_id: StringName = &"" ## Empty means available all year.

@export_category("Stats") ## The gameplay properties of the enemy.
@export var enemyHealth: int = 50 ## The amount of health the enemy has.
@export var enemySpeed: int = 200 ## The movement speed of the enemy.
@export_range(0, 2.0, 0.01) var reaction_time: float = 0.01 ## Time to turn toward the player and accelerate from a stop.
@export var weakElements: Array[StringName] = []
@export var resistantElements: Array[StringName] = []
@export_group("Attack") ## The enemy's attacks.
@export var enemyAttack: EnemyAttack ## The damages that the enemy deals.
@export_group("AI")
@export var enemyType: AI_types = AI_types.RUSH
@export var range_to_keep: int = 0

@export_category("Visual") ## The visual properties of the enemy.
@export var enemySprite: Texture ## The texture used to display the enemy.
@export var glowmap: Texture2D ## Emissive texture layered above the enemy.
@export_range(0.0, 10.0, 0.01) var lightmap_intensity: float = 1.0 ## Multiplies the glowmap HDR brightness.
@export var lightmap_tint: Color = Color.WHITE ## Tint applied to the glowmap.
@export var enemyCollider: Shape2D ## The size of the enemy's collider.
@export_category("Death Scene")
@export_color_no_alpha var bloodColor: Color = Color(0.63, 0.0, 0.01, 0.671)
@export var bloodSprite:Texture = preload("res://assets/textures/utils/blood_decal.png")
@export_group("Ragdoll", "")
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "ragdoll") var has_ragdoll: bool = false
@export var ragdollScene: PackedScene
@export var ragdollList: Array[Ragdoll]
@export var ragdollDespawnTime: int = 30
