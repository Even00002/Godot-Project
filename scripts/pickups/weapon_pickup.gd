extends Area2D

const INTERACT_RANGE := 60.0

@export var weapon_data: Weapon
@onready var icon: Sprite2D = $Sprite2D

var _prompt := Label.new()

func _ready() -> void:
	add_to_group("WeaponPickups")
	add_to_group("Interactables")
	if weapon_data != null:
		icon.texture = weapon_data.weaponIcon if weapon_data.weaponIcon != null else weapon_data.weaponRSprite
		_prompt.text = "%s  •  %s" % [weapon_data.weaponName, "Tap USE" if Settings.touch_controls else "Press F"]
	_prompt.position = Vector2(-120, -55)
	_prompt.size.x = 240
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.z_index = 6
	add_child(_prompt)
	_prompt.hide()

func _process(_delta: float) -> void:
	var player = get_tree().get_first_node_in_group("Player")
	_prompt.visible = player != null and player.nearest_interactable() == self

func can_interact(player: Node2D) -> bool:
	return weapon_data != null and not is_queued_for_deletion() and global_position.distance_to(player.global_position) <= INTERACT_RANGE

func interact(player: Node2D) -> void:
	queue_free()
	player.collect_weapon(weapon_data)


func _on_despawn_timer_timeout() -> void:
	queue_free()
