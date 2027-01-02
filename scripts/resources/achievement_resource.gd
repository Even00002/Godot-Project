# Titre: Ressource Achievement
# Auteur: Kayros Steelhand

class_name Achievement
extends Resource

@export var id: StringName
@export var title: String
@export_multiline var description: String
@export var stat: StringName
@export var target: int = 1
@export var trigger: StringName ## Triggered achievement; empty uses stat/target.
@export var trigger_upgrade_id: StringName ## Upgrade resource/name/perk ID.
@export_range(0, 100) var trigger_upgrade_count: int = 0 ## Acquisitions of trigger_upgrade_id.
@export var trigger_distinct_upgrade_ids: Array[StringName] = [] ## Specific upgrades to count.
@export_range(0, 100) var trigger_distinct_count: int = 0 ## Distinct listed upgrades required.
@export var trigger_distinct_exact: bool = false ## Exact count instead of at least.
