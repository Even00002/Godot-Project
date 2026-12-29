# Titre: Menu Options
# Auteur: ClaudeAI

extends Control

signal closed

var as_overlay: bool = false ## Ouvert depuis la pause : on ne change pas de scène.

@onready var volume_slider: HSlider = $Center/VBox/Volume
@onready var blood_check: TextureButton = $Center/VBox/Blood


func _ready() -> void:
	volume_slider.value = Settings.volume
	blood_check.button_pressed = Settings.blood_enabled
	volume_slider.value_changed.connect(Settings.set_volume)
	blood_check.toggled.connect(func(on: bool): Settings.blood_enabled = on)
	var touch_check := CheckButton.new()
	touch_check.text = "TOUCH CONTROLS"
	touch_check.button_pressed = Settings.touch_controls
	touch_check.toggled.connect(func(on: bool): Settings.touch_controls = on)
	$Center/VBox.add_child(touch_check)
	$Center/VBox.move_child(touch_check, $Center/VBox/Back.get_index())
	var music_check := CheckButton.new()
	music_check.text = "MUSIC"
	music_check.button_pressed = Settings.music_enabled
	music_check.toggled.connect(func(on: bool): Settings.music_enabled = on)
	$Center/VBox.add_child(music_check)
	$Center/VBox.move_child(music_check, $Center/VBox/Volume.get_index() + 1)
	touch_check.visible = not as_overlay # Appliqué au début d'une partie seulement.
	$Center/VBox/Back.pressed.connect(_on_back_pressed)


func _on_back_pressed() -> void:
	Settings.save()
	if as_overlay:
		closed.emit()
		queue_free()
		return
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
