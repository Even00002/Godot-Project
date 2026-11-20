# Titre: Ressource Enemy
# Auteur: Kayros Steelhand (Louan Baconnier)

class_name Enemy
extends Resource

@export var enemyName: String ## The enemy name.
@export_range(1, 5) var enemyTier: int
@export var enemyXp: int ## The amount of xp dropped by the enemy.


@export_category("Stats") ## The gameplay properties of the enemy.
@export var enemyHealth: int = 50 ## The amount of health the enemy has.
@export var enemySpeed: int = 200 ## The movement speed of the enemy.
@export_group("Attack") ## The enemy's attacks.
@export var enemyAttack: EnemyAttack ## The damages that the enemy deals.


@export_category("Visual") ## The visual properties of the enemy.
@export var enemySprite: Texture ## The texture used to display the enemy.
@export var enemyCollider: Shape2D ## The size of the enemy's collider.
