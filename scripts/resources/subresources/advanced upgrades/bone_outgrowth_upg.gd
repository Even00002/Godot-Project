# Titre: Bone Outgrowth
# Auteur: ClaudeAI

class_name BoneOutgrowthUpgrade
extends Upgrade


func _apply_effect(target) -> void:
	target.bone_outgrowth = true
	target.barehand_melee_multiplier = 2.5
	target.barehand_reach_multiplier = 1.6
	target.set_weapon()
