# Titre: Menu d'upgrades
# Auteur: Kayros Steelhand (Louan Baconnier), ClaudeAI

extends CanvasLayer

signal upgrade_chosen(upgrade: Upgrade)

const CARD_SIZE := Vector2(220, 340)
const CARD_SPACING := 20
const SCREEN_MARGIN := 0.9 ## Part de la largeur de l'écran utilisable.
const REASON := &"upgrade"

@export var card_scene: PackedScene ## scenes/ui/upgrade_card.tscn

@onready var choices_container: HBoxContainer = $Center/VBox/Choices

var _choices: Array[Upgrade] = []
var _selected_index: int = -1
var _confirm_button: TextTextureButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # Doit tourner pendant la pause.
	hide()


# Affiche le menu avec autant de boutons que d'upgrades proposées.
func open(choices: Array[Upgrade]) -> void:
	_choices = choices
	_selected_index = -1
	_clear_buttons()
	if _confirm_button == null:
		_confirm_button = TextTextureButton.new()
		_confirm_button.text = "CONFIRMER"
		_confirm_button.disabled = true
		_confirm_button.pressed.connect(_confirm_choice)
		$Center/VBox.add_child(_confirm_button)
	_confirm_button.disabled = true
	
	choices_container.add_theme_constant_override("separation", CARD_SPACING)
	var card_size := _compute_card_size(choices.size())
	for i in choices.size():
		_add_card(choices[i], i, card_size)
	
	show()
	PauseManager.request_pause(REASON)
	# Pas de focus automatique : Espace (parade) validerait une carte par erreur.


func _clear_buttons() -> void:
	for child in choices_container.get_children():
		choices_container.remove_child(child) # Retiré tout de suite pour ne pas fausser le layout.
		child.queue_free()


func _add_card(upgrade: Upgrade, index: int, card_size: Vector2) -> void:
	var card: UpgradeCard = card_scene.instantiate()
	card.custom_minimum_size = card_size
	card.custom_maximum_size = card_size
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER # Hauteur = minimum, pas étirée.
	choices_container.add_child(card)
	card.setup(upgrade, card_size.x / CARD_SIZE.x)
	card.pressed.connect(_on_choice_pressed.bind(index))


func _compute_card_size(count: int) -> Vector2:
	var available := get_viewport().get_visible_rect().size.x * SCREEN_MARGIN
	var total_spacing := CARD_SPACING * (count - 1)
	var width := minf(CARD_SIZE.x, (available - total_spacing) / count)
	return Vector2(width, width * CARD_SIZE.y / CARD_SIZE.x) # Garde le ratio.


func close() -> void:
	hide()
	PauseManager.release_pause(REASON)


func _on_choice_pressed(index: int) -> void:
	_selected_index = index
	_confirm_button.disabled = false
	_confirm_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_confirm_button.text = "CONFIRMER : " + _choices[index].upgradeName


func _confirm_choice() -> void:
	if _selected_index < 0 or _selected_index >= _choices.size():
		return
	var chosen := _choices[_selected_index]
	close()
	upgrade_chosen.emit(chosen)
