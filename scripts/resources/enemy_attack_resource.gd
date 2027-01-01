# Titre: Ressource EnemyAttack
# Auteur: Kayros Steelhand (Louan Baconnier)

class_name EnemyAttack
extends Resource


@export_group("Melee", "")
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "") var attackMelee: bool ## Is the attack at melee?
@export var meleeDamage: int = 10 ## How much damage does this attack deal.
@export var meleeRange: int = 30 ## From how far can the enemy hit the player with this attack?
@export var meleeRadius: float = 22.0 ## Radius of the hit area, in pixels. Bosses only: also sets the size of the warning zone.
@export var meleePos: Vector2

@export_group("Ranged", "")
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "") var attackRanged: bool ## Is the attack a projectile?
@export var rangedDistance: int = 300 ## At which range the enemy starts attacking.
@export var rangedProjectile: Projectile ## What does it throw at the player.

@export_group("Global")
@export var windup: float = 0.3 ## Melee warning time before the hit, so it can be parried.
@export var attackDelay: float ## How much time does the enemy have to wait before attacking again.
@export var attackSoundHit: Array[AudioStream]
@export var attackSoundMiss: Array[AudioStream]
@export_group("Screen Shake")
@export_range(0.0, 30.0, 0.1) var shake_strength: float = 0.0
@export_range(0.0, 2.0, 0.01) var shake_duration: float = 0.0
@export var shake_freeze: bool = false

@export_group("Trail")
@export_flags("Part 1", "Part 2", "Part 3", "Part 4", "Part 5", "Part 6") var trailParts: int = 0 ## Boss parts that leave a trail.
@export var trailColor: Color = Color(1.0, 0.3, 0.2, 0.6)
@export var trailDuration: float = 0.0 ## 0 = length of the attack animation.

@export_group("Advanced")
@export var abilities: Array[AttackAbility] ## Custom attacks. If not empty, replaces melee/ranged.
@export var triggerRange: float = 0.0 ## Distance at which the attack starts. 0 = automatic.
@export var cooldown: float = 0.0 ## Seconds before THIS attack can be used again.
@export var followUp: int = -1 ## Index in bossPattern of the attack used right after this one. -1 = none.
@export_group("Counterplay")
@export var parryStunsBoss: bool = false ## The boss is stunned when this attack is parried.
@export var parryStunDuration: float = 0.5
@export var playerMovementStun: float = 0.0 ## Short movement-only stun when the attack hits.
@export var playerKnockback: float = 0.0 ## Slight knockback when the attack hits.

var damageMultiplier: float = 1.0 ## Réglé par la difficulté (game_logic).
