# Titre: Monde du shop
# Auteur: ClaudeAI

extends Node2D

const WardrobeScene := preload("res://scenes/ui/shop_wardrobe.tscn")
const TouchControls := preload("res://scripts/shop/shop_touch_controls.gd")
const REASON := &"shop_wardrobe"

var _wardrobe: Control
var _shop_position := Vector2.ZERO

@onready var message: Label = $Message


func _ready() -> void:
	add_to_group(&"ShopWorld")
	message.hide()
	Profile.apply_to($PlayerChar/Visual)
	_shop_position = $PlayerChar.global_position
	var training := get_node_or_null("TrainingRoom")
	if training != null:
		var training_player := training.get_node_or_null("PlayerChar")
		if training_player != null:
			training_player.queue_free()
	if Settings.touch_controls:
		var touch := TouchControls.new()
		touch.player = $PlayerChar
		add_child(touch)


func _process(_delta: float) -> void:
	var target: Node2D = $PlayerChar.nearest_interactable()
	var prompt := $PlayerChar/Prompt as Label
	var text := ""
	if target != null and "prompt" in target:
		text = "E - " + target.prompt
	elif target != null and target.is_in_group(&"WeaponPickups"):
		text = "E - " + target.weapon_data.weaponName
	prompt.text = text
	prompt.visible = target != null


func open_wardrobe() -> void:
	if is_instance_valid(_wardrobe):
		return
	_wardrobe = WardrobeScene.instantiate()
	_wardrobe.wardrobe_only = true
	_wardrobe.closed.connect(_close_wardrobe)
	add_child(_wardrobe)
	PauseManager.request_pause(REASON)


func _close_wardrobe() -> void:
	if is_instance_valid(_wardrobe):
		_wardrobe.queue_free()
		_wardrobe = null
	Profile.apply_to($PlayerChar/Visual)
	PauseManager.release_pause(REASON)


func enter_training() -> void:
	_shop_position = $PlayerChar.global_position
	var training := $TrainingRoom
	$PlayerChar.global_position = training.global_position + Vector2(576, 470)
	$PlayerChar/PlayerCam.make_current()


func leave_training() -> void:
	$PlayerChar.global_position = _shop_position
	$PlayerChar/PlayerCam.make_current()


func _announce(text: String) -> void:
	message.text = text
	message.show()
	get_tree().create_timer(2.5, false).timeout.connect(message.hide)
