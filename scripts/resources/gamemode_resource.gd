class_name GameMode
extends Resource


@export var modeName: String
@export var modeIcon: Texture
@export var buttonName: String
@export var locked: bool = false ## Settings are shown but cannot be changed.


@export_group("Endless Settings", "endless_")
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "Toggle Endless") var endless_enable: bool = false
@export var endless_baseAmount: int = 5 ## Enemy count of the first wave.
@export var endless_healthIncrease: float = 0.05 ## Health added each new wave. (+ %)
@export var endless_enemyIncrease: float = 0.1 ## How many enemies to add each new wave. (+ %)
@export var endless_useTierInstead: bool = false ## Experimental mode to replace enemy amount by enemy tier.
@export var endless_tierIncreaseMin: int = 2 ## If Tier used, calculate the min 'points' to allocate to enemies spawning.
@export var endless_tierIncreaseMax: int = 5 ## If Tier used, calculate the max 'points' to allocate to enemies spawning.
@export var endless_enemyPool: Array[Enemy] ## Which enemies can spawn?
@export var endless_bossWaves: int = 5 ## On which bases are boss waves. (Default at 5: 5, 10, 15, 20, 25, etc...)
@export var endless_bossPool: Array[Enemy]


@export_group("Classic Settings")
@export var enemyPool: Array[Enemy] ## Used when randomFromPool is on, or by wave entries without enemy type.
@export var bossPool: Array[Enemy] ## Bosses of the boss waves (classic and custom).
@export var randomFromPool: bool = false ## Waves keep their size but draw enemies from enemyPool.
@export var allowPresets: bool = false
@export var waves: Array[Wave]
@export var bossWaves: Array[int]
@export var waveWait: float = 8
@export var winWave: int = -1 ## -1 is actual endless, no end wave. Other values defines the wave chosen to be "the last".


@export_group("Sub Bosses", "miniBoss")
@export var miniBossPool: Array[Enemy] ## Boss resources with isSubBoss enabled.
@export_range(0.0, 1.0, 0.05) var miniBossChance: float = 0.25 ## Chance per wave.
@export var miniBossMax: int = 1 ## Maximum per wave.
@export var miniBossMinWave: int = 3

@export_group("Difficulty")
@export var enemyAmountMultiplier: float = 1.0
@export var enemyHealthMultiplier: float = 1.0
@export var enemySpeedMultiplier: float = 1.0
@export var enemyDamageMultiplier: float = 1.0
@export var spawnIntervalMultiplier: float = 1.0 ## Lower means enemies spawn faster.

@export_group("Player")
@export var playerHealthMultiplier: float = 1.0
@export var playerManaRegenMultiplier: float = 1.0
@export var xpMultiplier: float = 1.0
@export_range(1, 5) var upgradeChoices: int = 3


@export_category("Input Settings")
@export_flags("Enemy Increase", "Use Tier", "Tier Increase", "Wave Delay", "Boss Waves", "Wave Amount", "Enemy Health", "Enemy Speed", "Enemy Damage", "Enemy Amount", "XP Gain", "Player Health", "Mana Regen", "Upgrade Choices", "Spawn Interval", "Health Increase", "Endless Toggle", "Random From Pool", "Enemy Pools", "Sub Boss Chance", "Sub Boss Max") var editable: int
