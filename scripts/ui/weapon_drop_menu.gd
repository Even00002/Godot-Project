# Titre: Menu d'arme trouvée
# Auteur: ClaudeAI

extends CanvasLayer

signal decided(equip: bool)

const REASON := &"weapon_drop"


func open(current: Weapon, found: Weapon) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 2
	$Center/Panel/Box/Title.text = "NEW WEAPON: " + found.weaponName
	$Center/Panel/Box/Damage.text = "Damage bonus: %d  (current: %d)" % [found.damageBonus, current.damageBonus]
	$Center/Panel/Box/Cooldown.text = "Attack cooldown: %.2f s  (current: %.2f s)" % [found.attackSpeed, current.attackSpeed]
	$Center/Panel/Box/Equip.pressed.connect(_choose.bind(true))
	$Center/Panel/Box/Leave.pressed.connect(_choose.bind(false))
	PauseManager.request_pause(REASON)


func _choose(equip: bool) -> void:
	PauseManager.release_pause(REASON)
	decided.emit(equip)
	queue_free()
