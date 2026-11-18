class_name Projectile
extends Resource

@export var projectileSprite: Texture ## The projectile's texture.

@export var projectileSpeed: int = 400 ## The projectile's speed.
@export var projectileDamage: int = 10 ## The projectile's damage.
@export_group("Has Trail", "trail")
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "") var trailEnable: bool ## Do the projectile leave a trail of particle behind?
@export var trailParticles: ParticleProcessMaterial ## Replace later, what does the particles look like.
