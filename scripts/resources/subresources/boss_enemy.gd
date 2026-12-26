class_name Boss
extends Enemy


@export var bossName: String ## Displayed in the bossbar

@export var bossDrop: Weapon
@export var bossPattern: Array[EnemyAttack]
@export_category("Animations")
@export var patternAnims: Array[String]
@export var walkingAnim: String

@export_category("Body Parts")
@export var parts: Array[Texture]
@export var parts_pos: Array[Vector2]
