extends Area2D

@export var weapon_data: Weapon
@onready var icon: Sprite2D = $Sprite2D

func _ready() -> void:
	add_to_group("WeaponPickups")
	#body_entered.connect(_on_body_entered)
	if weapon_data != null:
		icon.texture = weapon_data.weaponIcon if weapon_data.weaponIcon != null else weapon_data.weaponRSprite

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("collect_weapon"):
		set_deferred("monitoring", false)
		body.call_deferred("collect_weapon", weapon_data)
		queue_free()


func _on_despawn_timer_timeout() -> void:
	queue_free()
