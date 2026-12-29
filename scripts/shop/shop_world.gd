# Titre: Monde du shop
# Auteur: ClaudeAI

extends Node2D

const WardrobeScene := preload("res://scenes/ui/shop_wardrobe.tscn")
const TouchControls := preload("res://scripts/shop/shop_touch_controls.gd")
const REASON := &"shop_wardrobe"

var _wardrobe: Control

@onready var message: Label = $Message


func _ready() -> void:
	add_to_group(&"ShopWorld")
	message.hide()
	Profile.apply_to($Player/Visual)
	if Settings.touch_controls:
		var touch := TouchControls.new()
		touch.player = $Player
		add_child(touch)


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
	Profile.apply_to($Player/Visual)
	PauseManager.release_pause(REASON)


func _announce(text: String) -> void:
	message.text = text
	message.show()
	get_tree().create_timer(2.5, false).timeout.connect(message.hide)
