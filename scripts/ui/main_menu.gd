extends Control


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_new_game_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/gamemode_menu.tscn")

func _on_option_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/options_menu.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_shop_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/shop_menu.tscn")


func _on_achievements_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/achievements_menu.tscn")
