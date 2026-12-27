# Titre: Rayon
# Auteur: ClaudeAI

extends Node2D

var data: BeamAbility
var source
var damage: int
var _time: float = 0.0
var _hit: bool = false


func setup(ability: BeamAbility, boss, amount: int) -> void:
	data = ability
	source = boss
	damage = amount
	z_index = 3


func _physics_process(delta: float) -> void:
	_time += delta
	if not is_instance_valid(source) or _time >= data.windup + data.duration:
		queue_free()
		return
	global_position = source.global_position
	if _time >= data.windup:
		rotation += deg_to_rad(data.rotationSpeed) * delta
		var body: CollisionShape2D = source.player.get_node("Collider")
		var local := to_local(body.global_position)
		var closest := Geometry2D.get_closest_point_to_segment(local, Vector2.ZERO, Vector2(data.length, 0))
		if not _hit and local.distance_to(closest) <= data.width / 2.0 + body.shape.radius:
			_hit = true
			source.player.damage(damage)
	queue_redraw()


func _draw() -> void:
	var end := Vector2(data.length, 0)
	if _time < data.windup: # Annonce : se remplit jusqu'au tir.
		var ratio := _time / data.windup
		draw_line(Vector2.ZERO, end, Color(data.color, 0.15), data.width)
		draw_line(Vector2.ZERO, end, Color(data.color, 0.4), data.width * ratio)
	else:
		draw_line(Vector2.ZERO, end, Color(data.color, 0.85), data.width)
		draw_line(Vector2.ZERO, end, Color.WHITE, data.width * 0.35)
