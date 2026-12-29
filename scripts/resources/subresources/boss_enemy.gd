class_name Boss
extends Enemy


@export var bossName: String ## Displayed in the bossbar
@export var isSubBoss: bool = false ## Spawns among normal enemies: no boss bar, boss music or boss reward.
@export var visualScale: float = 1.0
@export var bossMusic: AudioStream
@export var phase2: Boss ## Ressource indépendante utilisée après la mort de cette phase.
@export var isPaladin: bool = false
@export var shieldResistance: float = 0.85
@export var turnSpeed: float = 0.45

@export var bossDrop: Weapon ## Legacy guaranteed drop, used if weaponPool is empty.
@export var weaponPool: Array[Weapon] = [] ## Weapons this boss can drop.
@export var weaponRarityWeights: Array[float] = [60.0, 25.0, 10.0, 4.0, 1.0]
@export var bossPattern: Array[EnemyAttack]
@export_category("Animations")
@export var patternAnims: Array[String]
@export var walkingAnim: String

@export_category("Body Parts")
@export var parts: Array[Texture]
@export var parts_pos: Array[Vector2]
