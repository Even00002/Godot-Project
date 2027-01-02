# Titre: Ressource Projectile
# Auteur: Kayros Steelhand (Louan Baconnier)

class_name Projectile
extends Resource

enum Element { NONE, FIRE, ICE, LIGHTNING, DARK, PHYSICAL, POISON }
@export var element: Element = Element.NONE
@export var projectileSprite: Texture ## The projectile's texture.
@export_range(0.01, 10.0, 0.01) var texture_scale: float = 1.0 ## Multiplies the projectile texture scale.
@export var traderLocked: bool = false

@export var projectileSpeed: int = 400 ## The projectile's speed.
@export var projectileDamage: int = 10 ## The projectile's damage.
@export var projectileCost: float = 5 ## The projectile's price in mana.
@export_group("Splash")
@export var splashRadius: float = 0.0 ## Area damage radius. 0 = no area damage.
@export var splashMinFactor: float = 0.5 ## Damage ratio at the edge of the area.
@export_group("Chain")
@export var chainTargets: int = 0 ## Additional enemies hit after the first one.
@export var chainRange: float = 250.0
@export var chainDamageFactor: float = 0.75 ## Damage kept at each bounce.

@export_group("Has Trail", "trail")
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "") var trailEnable: bool ## Do the projectile leave a trail of particle behind?
@export var trailParticles: PackedScene ## Replace later, what does the particles look like.
"script"
@export var projectileEffect: PackedScene

@export_group("Status")
@export var poisonDamagePerTick: int = 0
@export var poisonDuration: float = 0.0
