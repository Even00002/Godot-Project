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
@export var parts_scale: Array[Vector2] ## One scale per body part, parallel to parts.
@export var parts_glowmaps: Array[Texture2D] ## One emissive texture per body part, parallel to parts.
@export var part_particles: Array[PackedScene] ## Particle scenes instantiated on body parts.
@export var part_particle_indices: Array[int] ## Body part index for each particle scene.
@export var part_particle_positions: Array[Vector2] ## Relative position on the target part.

@export_category("Spawn Animation")
@export var spawn_sound: AudioStream ## Played when the boss spawn begins.
@export var spawn_scene: PackedScene ## Scene instantiated for the boss entrance.
@export var spawn_animation: StringName ## AnimationPlayer animation name; empty uses the first.
@export_range(0.0, 10.0, 0.1) var spawn_duration: float = 1.0 ## Used when no animation is available.
@export var spawn_hide_boss: bool = false ## Hides the boss while the entrance plays.
