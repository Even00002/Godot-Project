extends RigidBody2D

@export var currentRagdoll: Ragdoll

@onready var despawnTimer = $DespawnTimer
@onready var ragdollSprite = $Sprite2D
@onready var ragdollCol = $CollisionShape2D

@export var delay_despawn = 15
@export var death_velocity: Vector2 = Vector2.ZERO

var _decal_timer: Timer

func _ready() -> void:
	add_to_group(&"Ragdolls")
	collision_layer = 2
	collision_mask = 2
	linear_damp = 6.0
	angular_damp = 10.0
	call_deferred("_scatter_spawn")
	despawnTimer.connect("timeout", despawn)
	ragdollSprite.texture = currentRagdoll.ragdollTextures[randi_range(0, (len(currentRagdoll.ragdollTextures) - 1))]
	var ragdoll_scale = randf_range(currentRagdoll.ragdollMinScale, currentRagdoll.ragdollMaxScale)
	ragdollSprite.scale.x = ragdollSprite.scale.x * ragdoll_scale
	ragdollSprite.scale.y = ragdollSprite.scale.y * ragdoll_scale
	ragdollCol.shape.radius = ragdollCol.shape.radius * ragdoll_scale
	ragdollSprite.self_modulate = currentRagdoll.ragdollTint
	mass = randf_range(currentRagdoll.ragdollMinWeight, currentRagdoll.ragdollMaxWeight)
	var impulse := Vector2.ZERO
	if death_velocity.length_squared() > 0.0:
		var direction := death_velocity.normalized()
		var tangent := Vector2(-direction.y, direction.x)
		impulse = direction * death_velocity.length() * randf_range(1.7, 4.2)
		impulse += tangent * randf_range(-180.0, 180.0)
	else:
		var angle := randf() * TAU
		impulse = Vector2.RIGHT.rotated(angle) * randf_range(800.0, 1600.0)
	apply_central_impulse(impulse)
	apply_torque_impulse(randf_range(-450.0, 450.0))
	linear_velocity = linear_velocity.limit_length(1500.0)
	despawnTimer.start(delay_despawn)
	_create_decal_timer()

func _process(_delta: float) -> void:
	pass


func despawn():
	var parent := get_parent()
	if parent == null:
		return
	if ragdollSprite.region_enabled or ragdollSprite.flip_h or ragdollSprite.flip_v:
		var sprite := _make_static_sprite()
		sprite.global_transform = ragdollSprite.global_transform
	else:
		var batched := RagdollBatch.add_sprite(ragdollSprite.texture, ragdollSprite.global_transform, ragdollSprite.modulate, ragdollSprite.self_modulate)
		if not batched:
			var sprite := _make_static_sprite()
			sprite.global_transform = ragdollSprite.global_transform
	remove_from_group(&"Ragdolls")
	collision_layer = 0
	collision_mask = 0
	if _decal_timer != null:
		_decal_timer.stop()
	queue_free()


func _make_static_sprite() -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = ragdollSprite.texture
	sprite.offset = ragdollSprite.offset
	sprite.centered = ragdollSprite.centered
	sprite.flip_h = ragdollSprite.flip_h
	sprite.flip_v = ragdollSprite.flip_v
	sprite.region_enabled = ragdollSprite.region_enabled
	sprite.region_rect = ragdollSprite.region_rect
	sprite.texture_filter = ragdollSprite.texture_filter
	sprite.modulate = ragdollSprite.modulate
	sprite.self_modulate = ragdollSprite.self_modulate
	sprite.z_index = z_index
	get_parent().add_child(sprite)
	return sprite


func _scatter_spawn() -> void:
	global_position += Vector2(randf_range(-28.0, 28.0), randf_range(-28.0, 28.0))


func _create_decal_timer() -> void:
	_decal_timer = Timer.new()
	_decal_timer.one_shot = false
	_decal_timer.timeout.connect(_on_decal_timer_timeout)
	add_child(_decal_timer)
	_decal_timer.wait_time = _random_decal_interval()
	_decal_timer.start()


func _random_decal_interval() -> float:
	var interval := currentRagdoll.decalInterval
	return randf_range(interval * 0.7, interval * 1.3)


func _on_decal_timer_timeout() -> void:
	if linear_velocity.length_squared() >= 25.0 or absf(angular_velocity) >= 10.0:
		_drop_decal()
	_decal_timer.wait_time = _random_decal_interval()


func _drop_decal() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var color := currentRagdoll.decalColor
	if color == Color.WHITE:
		color = currentRagdoll.ragdollTint
		color[3] = randf_range(0.2, 0.5)
	color.a = randf_range(0.25, 0.65)
	var decal := Sprite2D.new()
	decal.texture = currentRagdoll.decalTexture
	decal.modulate = color
	decal.z_index = -3
	decal.scale = Vector2(
		randf_range(currentRagdoll.decalMinScale, currentRagdoll.decalMaxScale),
		randf_range(currentRagdoll.decalMinScale, currentRagdoll.decalMaxScale)
	)
	decal.rotation = randf_range(-PI, PI)
	parent.add_child(decal)
	decal.global_position = global_position


func _on_despawn_timer_timeout() -> void:
	pass # Replace with function body.
