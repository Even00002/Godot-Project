class_name OverthinkerUpgrade
extends Upgrade


func _apply_modifiers(target):
	target.upgrade_choice_count += 1
