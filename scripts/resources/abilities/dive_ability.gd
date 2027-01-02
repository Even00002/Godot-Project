# Titre: Dive Attack
# Auteur: ClaudeAI

class_name DiveAbility
extends AttackAbility

const Marker := preload("res://scripts/enemies/attack_marker.gd")

@export var rise_duration: float = 0.7
@export var follow_duration: float = 1.2
@export var land_windup: float = 0.55
@export var scale_peak: float = 1.35
@export var damage: int = 25
@export var radius: float = 80.0
@export var shadow_texture: Texture2D = preload("res://assets/textures/utils/light.png")
@export var shadow_scale: float = 0.7
@export var shadow_alpha: float = 0.35
@export var player_movement_stun: float = 0.1
@export var player_knockback: float = 0.5


func _execute(boss, _iteration: int, damage_multiplier: float) -> void:
	handles_shake = true
	var base_scale: Vector2 = boss.scale
	var peak_scale := base_scale * scale_peak
	var old_collision_layer: int = boss.collision_layer
	var old_collision_mask: int = boss.collision_mask
	boss.collision_layer = 0
	boss.collision_mask = 0
	boss.dive_invulnerable = true
	_shake()
	var rise: Tween = boss.create_tween()
	rise.tween_property(boss, "scale", peak_scale, rise_duration)
	await rise.finished
	boss.visible = false
	var shadow := Sprite2D.new()
	shadow.texture = shadow_texture
	shadow.scale = Vector2(shadow_scale, shadow_scale)
	shadow.modulate = Color(0.0, 0.0, 0.0, shadow_alpha)
	shadow.z_index = -3
	boss.get_parent().get_parent().add_child(shadow)
	var elapsed := 0.0
	while elapsed < follow_duration:
		await boss.get_tree().physics_frame
		if not is_instance_valid(boss):
			shadow.queue_free()
			return
		elapsed += boss.get_physics_process_delta_time()
		boss.global_position = boss.player.global_position
		shadow.global_position = boss.player.global_position
	var land: Tween = boss.create_tween()
	land.tween_property(shadow, "scale", Vector2(shadow_scale * 1.6, shadow_scale * 1.6), 0.25)
	await land.finished
	boss.visible = true
	boss.scale = base_scale
	var marker := Marker.new()
	marker.from = Vector2.ZERO
	marker.to = Vector2.ZERO
	marker.radius = radius
	marker.z_index = 1
	boss.get_parent().get_parent().add_child(marker)
	marker.global_position = boss.global_position
	marker.create_tween().tween_property(marker, "progress", 1.0, land_windup)
	await wait(boss, land_windup)
	_shake()
	var body: CollisionShape2D = boss.player.get_node("Collider")
	if marker.touches(body.global_position, body.shape.radius):
		boss.player.damage(roundi(damage * damage_multiplier))
		boss.player.apply_movement_hit(player_movement_stun, boss.global_position.direction_to(boss.player.global_position), player_knockback)
	marker.queue_free()
	shadow.queue_free()
	boss.collision_layer = old_collision_layer
	boss.collision_mask = old_collision_mask
	boss.dive_invulnerable = false
