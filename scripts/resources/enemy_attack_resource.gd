# Titre: Ressource EnemyAttack
# Auteur: Kayros Steelhand (Louan Baconnier)

class_name EnemyAttack
extends Resource


@export_group("Melee", "melee")
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "") var attackMelee: bool ## Is the attack at melee?
@export var meleeDamage: int = 10 ## How much damage does this attack deal.
@export var meleeRange: int = 30 ## From how far can the enemy hit the player with this attack?

@export_group("Ranged", "ranged")
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "") var attackRanged: bool ## Is the attack a projectile?
@export var rangedDistance: int = 300 ## At which range the enemy starts attacking.
@export var rangedProjectile: Projectile ## What does it throw at the player.

@export var attackDelay: float ## How much time does the enemy have to wait before attacking again.
