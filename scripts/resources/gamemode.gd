class_name GameMode
extends Resource


@export var modeName: String
@export var modeIcon: Texture
@export var buttonName: String


@export_group("Endless Settings", "endless_")
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "Toggle Endless") var endless_enable: bool = false
@export var endless_enemyIncrease: float = 0.1 ## How many enemies to add each new wave. (+ %)
@export var endless_useTierInstead: bool = false ## Experimental mode to replace enemy amount by enemy tier.
@export var endless_tierIncreaseMin: int = 2 ## If Tier used, calculate the min 'points' to allocate to enemies spawning.
@export var endless_tierIncreaseMax: int = 5 ## If Tier used, calculate the max 'points' to allocate to enemies spawning.
@export var endless_enemyPool: Array[Enemy] ## Which enemies can spawn?
@export var endless_bossWaves: int = 5 ## On which bases are boss waves. (Default at 5: 5, 10, 15, 20, 25, etc...)
@export var endless_bossPool: Array[Enemy]
@export var endless_winWave: int = -1 ## -1 is actual endless, no end wave. Other values defines the wave chosen to be "the last".

@export_group("Classic Settings")
@export var waves: Array[Wave]
@export var bossWaves: Array[int]
@export var waveWait: float = 8


@export_category("Input Settings")
@export_flags("Enemy Increase", "Use Tier", "Tier Increase", "Wave Delay", "Boss Waves", "Wave Amount") var editable: int
