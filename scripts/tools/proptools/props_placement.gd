# Title: Prop Placer
# Author: Kayros Steelhand (Louan Baconnier)


@tool
extends Node2D

@export_group("Variation Settings")
@export var min_scale: float = 0.8
@export var max_scale: float = 1.3
@export var flip_horizontal_randomly: bool = true
@export var textures: Array[Texture2D] = []

@export_group("Saved State (Auto-filled)")
## Stored on the root node so the level scene saves it
@export var selected_texture: Texture2D:
	set(value):
		selected_texture = value
		if is_node_ready() and sprite:
			sprite.texture = selected_texture

@export var selected_flip_h: bool = false:
	set(value):
		selected_flip_h = value
		if is_node_ready() and sprite:
			sprite.flip_h = selected_flip_h

@export_group("Editor Actions")
@export var randomize_now: bool = false:
	set(value):
		if value:
			apply_randomization()

@onready var sprite: Sprite2D = $Body/Sprite2D

func _ready() -> void:
	if Engine.is_editor_hint():
		if selected_texture == null:
			apply_randomization()
	
	# Applies the saved values in-game
	if sprite:
		sprite.texture = selected_texture
		sprite.flip_h = selected_flip_h

func apply_randomization() -> void:
	if not is_inside_tree():
		return
		
	var s := randf_range(min_scale, max_scale)
	scale = Vector2(s, s)
	
	if flip_horizontal_randomly:
		selected_flip_h = randf() > 0.5
		
	if textures.size() > 0:
		selected_texture = textures.pick_random()
