extends Node2D

@export var effect: SlowedEffect

@onready var particles = $IceExplosion/Particles
@onready var aoe_area = $IceExplosion
@onready var collision_shape = $IceExplosion/Col


func explode():
	particles.emitting = true
	
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = collision_shape.shape
	query.transform = collision_shape.global_transform
	query.collision_mask = aoe_area.collision_mask
	
	var results := get_world_2d().direct_space_state.intersect_shape(query)
	for hit in results:
		var target = hit.collider
		if target.is_in_group("Enemies"):
			effect.apply_effect(target, get_tree(), effect.eff_duration, effect.eff_value)


func _on_particles_finished() -> void:
	queue_free()
