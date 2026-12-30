# Titre: Monde du shop
# Auteur: ClaudeAI

extends Node2D

const WardrobeScene := preload("res://scenes/ui/shop_wardrobe.tscn")
const TouchControls := preload("res://scripts/ui/touch_controls.gd") ## Les mêmes qu'en partie.
const REASON := &"shop_wardrobe"

var _wardrobe: Control

@onready var message: Label = $Message


func _ready() -> void:
	add_to_group(&"ShopWorld")
	message.hide()
	Profile.apply_to($PlayerChar/Visual)
	
	# La caméra couvre le shop et la salle d'entraînement, à gauche.
	var camera: Camera2D = $PlayerChar/PlayerCam
	camera.limit_left = -1152
	camera.limit_right = 1152
	camera.limit_top = 0
	camera.limit_bottom = 648
	camera.make_current()
	camera.reset_smoothing()
	
	# L'infobulle ne doit pas tourner avec le joueur.
	var prompt := $PlayerChar/Prompt as Label
	prompt.top_level = true
	prompt.size = Vector2(360, 25)
	prompt.z_index = 10
	
	# Le message reste à l'écran quand la caméra bouge.
	var hud := CanvasLayer.new()
	add_child(hud)
	message.reparent(hud, false)
	
	if Settings.touch_controls:
		var layer := CanvasLayer.new()
		add_child(layer)
		var touch := TouchControls.new()
		touch.player = $PlayerChar
		layer.add_child(touch)


func _process(_delta: float) -> void:
	var target: Node2D = $PlayerChar.nearest_interactable()
	var prompt := $PlayerChar/Prompt as Label
	prompt.global_position = $PlayerChar.global_position + Vector2(-180, -65)
	prompt.visible = target != null
	if target == null:
		return
	var key := "USE" if Settings.touch_controls else _interact_key()
	if "prompt" in target:
		prompt.text = "%s - %s" % [key, target.prompt]
	elif target.is_in_group(&"WeaponPickups"):
		prompt.text = "%s - %s" % [key, target.weapon_data.weaponName]


func _interact_key() -> String:
	for event in InputMap.action_get_events("interact"):
		if event is InputEventKey:
			return OS.get_keycode_string(event.physical_keycode)
	return "?"


func open_wardrobe() -> void:
	if is_instance_valid(_wardrobe):
		return
	_wardrobe = WardrobeScene.instantiate()
	_wardrobe.wardrobe_only = true
	_wardrobe.closed.connect(_close_wardrobe)
	var layer := CanvasLayer.new() # Sans cela, le menu suit la caméra.
	layer.layer = 5
	add_child(layer)
	var dim := ColorRect.new() # Sépare le menu du décor.
	dim.color = Color(0.1, 0.08, 0.07, 0.92)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	layer.add_child(_wardrobe)
	PauseManager.request_pause(REASON)


func _close_wardrobe() -> void:
	if is_instance_valid(_wardrobe):
		_wardrobe.get_parent().queue_free()
		_wardrobe = null
	Profile.apply_to($PlayerChar/Visual)
	PauseManager.release_pause(REASON)


func _announce(text: String) -> void:
	message.text = text
	message.show()
	get_tree().create_timer(2.5, false).timeout.connect(message.hide)
