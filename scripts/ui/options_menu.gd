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
	var shake_check := $Center/VBox/ScreenShake
	shake_check.button_pressed = Settings.screen_shake
	shake_check.toggled.connect(func(on: bool): Settings.screen_shake = on)
	var touch_check := $Center/VBox/Touch
	touch_check.button_pressed = Settings.touch_controls
	touch_check.toggled.connect(func(on: bool): Settings.touch_controls = on)
	var music_check := $Center/VBox/Music
	music_check.button_pressed = Settings.music_enabled
	music_check.toggled.connect(func(on: bool): Settings.music_enabled = on)
	touch_check.visible = not as_overlay # Appliqué au début d'une partie seulement.
	$Center/VBox/Back.pressed.connect(_on_back_pressed)


func _on_back_pressed() -> void:
	Settings.save()
	if as_overlay:
		closed.emit()
		queue_free()
		return
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
