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
@export_range(0.0, 100.0, 0.1) var spawnWeight: float = 1.0 ## Relative chance when selecting this enemy from a pool.

@export_category("Stats") ## The gameplay properties of the enemy.
@export var enemyHealth: int = 50 ## The amount of health the enemy has.
@export var enemySpeed: int = 200 ## The movement speed of the enemy.
@export var weakElements: Array[StringName] = []
@export var resistantElements: Array[StringName] = []
@export_group("Attack") ## The enemy's attacks.
@export var enemyAttack: EnemyAttack ## The damages that the enemy deals.
@export_group("AI")
@export var enemyType: AI_types = AI_types.RUSH
@export var range_to_keep: int = 0

@export_category("Visual") ## The visual properties of the enemy.
@export var enemySprite: Texture ## The texture used to display the enemy.
@export var enemyCollider: Shape2D ## The size of the enemy's collider.
