extends Control


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var label := Label.new()
	label.text = "+%d coins (total: %d)" % [Profile.last_reward, Profile.coins]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	$VBoxContainer.add_child(label)
	$VBoxContainer.move_child(label, 1)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_new_game_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _on_back_to_menu_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()
