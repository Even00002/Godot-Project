# Titre: Menu Options
# Auteur: ClaudeAI

extends Control

@onready var volume_slider: HSlider = $Center/VBox/Volume
@onready var blood_check: TextureButton = $Center/VBox/Blood


func _ready() -> void:
	volume_slider.value = Settings.volume
	blood_check.button_pressed = Settings.blood_enabled
	volume_slider.value_changed.connect(Settings.set_volume)
	blood_check.toggled.connect(func(on: bool): Settings.blood_enabled = on)
	$Center/VBox/Back.pressed.connect(_on_back_pressed)


func _on_back_pressed() -> void:
	Settings.save()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
