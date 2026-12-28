class_name Trinket
extends Resource

enum Effect { ORBITAL_SHOTS, AUTO_PARRY, COPY_FIRE, COPY_ICE, COPY_LIGHTNING, COPY_CURRENT }
@export var trinketName: String
@export var trinketSprite: Texture2D
@export var trinketPrice: int = 10
@export var effect: Effect = Effect.ORBITAL_SHOTS
@export var projectile: Projectile
@export var cooldown: float = 2.0
@export var range: float = 250.0
@export var parryCooldown: float = 8.0
var traderLocked = false
