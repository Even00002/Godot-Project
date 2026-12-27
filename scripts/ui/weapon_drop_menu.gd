# Titre: Menu d'arme trouvée
# Auteur: ClaudeAI

extends CanvasLayer

signal decided(equip: bool)

const REASON := &"weapon_drop"


func open(current: Weapon, found: Weapon) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 2
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	_label(box, "NEW WEAPON: " + found.weaponName)
	_label(box, "Damage bonus: %d  (current: %d)" % [found.damageBonus, current.damageBonus])
	_label(box, "Attack cooldown: %.2f s  (current: %.2f s)" % [found.attackSpeed, current.attackSpeed])
	_button(box, "EQUIP", true)
	_button(box, "LEAVE", false)
	PauseManager.request_pause(REASON)


func _label(parent: Node, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)


func _button(parent: Node, text: String, equip: bool) -> void:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE # Espace (parade) ne doit pas valider.
	button.pressed.connect(func():
		PauseManager.release_pause(REASON)
		decided.emit(equip)
		queue_free())
	parent.add_child(button)
