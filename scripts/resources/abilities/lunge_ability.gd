# Titre: Charge (lunge)
# Auteur: ClaudeAI

class_name LungeAbility
extends AttackAbility

const Marker := preload("res://scripts/enemies/attack_marker.gd")

@export var distance: float = 450.0
@export var speed: float = 900.0
@export var angleOffset: float = 0.0 ## Degrees, relative to the direction of the player.
@export var aimAtPlayer: bool = true ## false: angleOffset is an absolute direction.
@export var windup: float = 0.7 ## Warning time.
@export var hitRadius: float = 60.0
@export var damage: int = 25 ## Hits at most once per lunge.


func _execute(boss, _iteration: int, damage_multiplier: float) -> void:
	handles_shake = true
	var angle := deg_to_rad(angleOffset)
	if aimAtPlayer:
		angle += boss.global_position.angle_to_point(boss.player.global_position)
	var direction := Vector2.from_angle(angle)
	boss.look_at(boss.global_position + direction)
	
	var marker := Marker.new()
	marker.from = Vector2.ZERO
	marker.to = direction * distance
	marker.radius = hitRadius
	marker.z_index = 1
	boss.get_parent().get_parent().add_child(marker)
	marker.global_position = boss.global_position
	marker.create_tween().tween_property(marker, "progress", 1.0, windup)
	var alive: bool = await wait(boss, windup)
	if is_instance_valid(marker):
		marker.queue_free()
	if not alive:
		return
	_shake()
	
	var tree: SceneTree = boss.get_tree()
	var passed: Array = [] # Corps traversés pendant la charge.
	var travelled := 0.0
	var hit := false
	while travelled < distance:
		await tree.physics_frame
		if not is_instance_valid(boss):
			return
		if tree.paused:
			continue
		var step: float = minf(speed * boss.get_physics_process_delta_time(), distance - travelled)
		travelled += step
		var collision = boss.move_and_collide(direction * step)
		if collision != null:
			var other = collision.get_collider()
			if not other is CharacterBody2D:
				break # Mur ou obstacle : la charge s'arrête.
			boss.add_collision_exception_with(other)
			passed.append(other)
		var body: CollisionShape2D = boss.player.get_node("Collider")
		if not hit and boss.global_position.distance_to(body.global_position) <= hitRadius + body.shape.radius:
			hit = true
			boss.player.damage(roundi(damage * damage_multiplier))
	for other in passed:
		if is_instance_valid(other):
			boss.remove_collision_exception_with(other)
