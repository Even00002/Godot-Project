# Titre: Ressource Projectile
# Auteur: Kayros Steelhand (Louan Baconnier)

class_name Projectile
extends Resource

@export var projectileSprite: Texture ## The projectile's texture.

@export var projectileSpeed: int = 400 ## The projectile's speed.
@export var projectileDamage: int = 10 ## The projectile's damage.
@export var projectileCost: float = 5 ## The projectile's price in mana.
@export_group("Has Trail", "trail")
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "") var trailEnable: bool ## Do the projectile leave a trail of particle behind?
@export var trailParticles: PackedScene ## Replace later, what does the particles look like.
"script"
@export var projectileEffect: PackedScene
