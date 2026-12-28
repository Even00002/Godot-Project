# Titre: Ressource Upgrade
# Auteur: Kayros Steelhand (Louan Baconnier)

class_name Upgrade
extends Resource

enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY }

@export var upgradeName: String ## The upgrade's name.
@export_multiline var upgradeDescription: String ## What the upgrade does.
@export var upgradeRarity: Rarity = Rarity.COMMON ## Used later to weight the random draw.
@export var upgradeIcon: Texture ## The texture frame.
@export var upgradeStyle: LabelSettings ## The texture's text settings. To avoid having white text on a white background.
@export var maxStacks: int = 0 ## If the upgrade can be stacked multiple times or not. (0 is unlimited)
@export var traderLocked: bool = false ## True means it cannot be sold by a trader.

@export var upgradeEffects: Array[Modifier] ## The basic effect of the upgrade.
## Leave empty if your effect is determined by a function. Then, write it in a subclass.

@export var isAdvanced: bool = false
@export_group("Compatibility")
@export var upgradeTags: Array[StringName] = [] ## Tags this upgrade belongs to.
@export var requiresTags: Array[StringName] = [] ## Tags that unlocks this upgrade.
@export var blocksTags: Array[StringName] = [] ## Taking this upgrade prevents these tags.
@export var unlocksTags: Array[StringName] = [] ## Taking this upgrade allows these otherwise-locked tags.

@export_group("Projectile Look", "projectile")
enum SpellTarget { ALL, FIRE, ICE, LIGHTNING }
@export var projectileTexture: Texture ## Replaces the texture of the targeted spell(s).
@export var projectileTarget: SpellTarget = SpellTarget.ALL
