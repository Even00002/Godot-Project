# Titre: Ressource Modifier
# Auteur: Kayros Steelhand (Louan Baconnier)

class_name Modifier
extends Resource


enum PLAYERSTATS {
	max_health,
	health_regen,
	max_mana,
	mana_regen,
	movement_speed,
	melee_damage,
	bonus_chain_targets,
	bonus_splash_radius,
	damage_bonus,
	damage_resistance,
	spell_cooldown_speed,
	crit_chance,
	crit_power,
	bonus_chain_range,
	max_dash
}

enum OPERATORS {
	add = 0,
	substract = 1,
	divide = 2,
	mult = 3
}

@export var targetStat: PLAYERSTATS
@export var modOperator: OPERATORS
@export var modValue: float
