# Titre: Ratelier d armes d entrainement
# Auteur: ClaudeAI

extends Area2D

@export var weapons: Array[Weapon] = []
@export var prompt: String = "Prendre une arme d'entraînement"
var _index := 0


func _ready() -> void:
	add_to_group(&"Interactables")


func can_interact(player: Node2D) -> bool:
	return global_position.distance_to(player.global_position) <= 90.0


func interact(player: Node) -> void:
	if weapons.is_empty():
		return
	if weapons[_index] == player.weapon:
		_index = (_index + 1) % weapons.size()
	player.equip_weapon(weapons[_index], false) # Rien ne tombe au sol.
	_index = (_index + 1) % weapons.size()
