class_name Weapon
extends Resource


enum Element { NONE, FIRE, ICE, LIGHTNING, DARK, PHYSICAL, POISON }
@export var weaponName: String ## The displayed name from the weapon
@export_enum("Common", "Uncommon", "Rare", "Epic", "Legendary") var rarity: int = 0
@export var weaponIcon: Texture ## The UI icon of the weapon
@export var weaponAnim: String ## The attack animation name in PlayerChar/Anim
@export var comboAnimations: Array[String] = [] ## Attack animations played in order; empty uses weaponAnim.
@export var traderLocked: bool = false ## True means it cannot be sold by a trader.
@export var weaponElement: Element = Element.PHYSICAL

@export_group("Sprites")
@export var weaponLSprite: Texture ## The left-hand texture when the weapon is equipped.
@export var weaponRSprite: Texture ## The right-hand texture when the weapon is equipped.
@export var leftHandOffset: Vector2 = Vector2.ZERO
@export var rightHandOffset: Vector2 = Vector2.ZERO
@export_group("Sounds")
@export var soundHit: Array[AudioStream]
@export var soundMiss: Array[AudioStream]
@export var soundParry: Array[AudioStream]

@export var trailColor: Color = Color(0.8, 0.9, 1.0, 0.5) ## Attack trail. Alpha 0 disables it.
@export_group("Gameplay")
@export var damageBonus: int ## The damage that this weapon adds to the player melee damage
@export var attackSpeed: float ## The cooldown between attacks.
@export var parryCooldown: float = 0.5
@export var parryWindow: float = 0.25 ## How long a parry blocks attacks.
@export_subgroup("Collider")
@export var damageZone: Shape2D ## The AOE of the weapon.
@export var zoneOffset: Vector2 ## The position of the AOE.
