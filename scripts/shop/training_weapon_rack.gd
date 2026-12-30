# Titre: Ratelier d armes d entrainement
# Auteur: ClaudeAI

extends Area2D

@export var weapons: Array[Weapon] = []
@export var prompt: String = "Prendre une arme d'entraînement"
var _index := 0


func _ready() -> void:
	add_to_group(&"Interactables")


func can_interact(_player: Node) -> bool:
	return true


func interact(player: Node) -> void:
	if weapons.is_empty():
		return
	player.equip_weapon(weapons[_index])
	_index = (_index + 1) % weapons.size()
