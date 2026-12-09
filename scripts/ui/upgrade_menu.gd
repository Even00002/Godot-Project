# Titre: Menu d'upgrades
# Auteur: Kayros Steelhand (Louan Baconnier), ClaudeAI

extends CanvasLayer

signal upgrade_chosen(upgrade: Upgrade)

const REASON := &"upgrade"

@onready var buttons: Array[Button] = [
	$Center/VBox/Choices/Choice1,
	$Center/VBox/Choices/Choice2,
	$Center/VBox/Choices/Choice3,
]

var _choices: Array[Upgrade] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # Doit tourner pendant la pause.
	hide()
	for i in buttons.size():
		buttons[i].pressed.connect(_on_choice_pressed.bind(i))


# Affiche le menu avec les upgrades proposées (3 max).
func open(choices: Array[Upgrade]) -> void:
	_choices = choices
	
	for i in buttons.size():
		if i < choices.size():
			var upgrade := choices[i]
			buttons[i].text = "%s\n\n%s" % [upgrade.upgradeName, upgrade.upgradeDescription]
			buttons[i].icon = upgrade.upgradeIcon
			buttons[i].show()
		else:
			buttons[i].hide() # Moins de 3 choix disponibles.
	
	show()
	PauseManager.request_pause(REASON)
	buttons[0].grab_focus() # Permet aussi de choisir au clavier/manette.


func close() -> void:
	hide()
	PauseManager.release_pause(REASON)


func _on_choice_pressed(index: int) -> void:
	var chosen := _choices[index]
	close()
	upgrade_chosen.emit(chosen)
