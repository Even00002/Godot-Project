# Titre: Upgrade de stats aléatoires
# Auteur: ClaudeAI

## Applique "amount" modificateurs différents tirés dans "choices".
class_name RandomStatsUpgrade
extends Upgrade

@export var choices: Array[Modifier]
@export var amount: int = 2


func _apply_effect(target):
	var pool := choices.duplicate()
	pool.shuffle()
	for i in mini(amount, pool.size()):
		target.add_modif(Modifier.PLAYERSTATS.keys()[pool[i].targetStat], pool[i].modOperator, pool[i].modValue)
