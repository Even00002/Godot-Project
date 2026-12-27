# Titre: Marqueur d'attaque
# Auteur: ClaudeAI

## Zone rouge au sol : le remplissage atteint le bord au moment de l'impact.
extends Node2D

var from: Vector2
var to: Vector2
var radius: float
var progress: float = 0.0:
	set(value):
		progress = value
		queue_redraw()


func _draw() -> void:
	var outline := _capsule(radius)
	draw_colored_polygon(outline, Color(1, 0, 0, 0.18))
	if progress > 0.05:
		draw_colored_polygon(_capsule(radius * progress), Color(1, 0, 0, 0.35))
	outline.append(outline[0])
	draw_polyline(outline, Color(1, 0.1, 0.1, 0.9), 2.0)


## Vrai si un cercle (le joueur) touche la zone dessinée.
func touches(point: Vector2, point_radius: float) -> bool:
	var local := to_local(point)
	var closest := Geometry2D.get_closest_point_to_segment(local, from, to)
	return local.distance_to(closest) <= radius + point_radius


func _capsule(r: float) -> PackedVector2Array:
	if from.distance_to(to) < 1.0:
		var circle := PackedVector2Array()
		for i in 32:
			circle.append(from + Vector2.from_angle(TAU * i / 32.0) * r)
		return circle
	return Geometry2D.offset_polyline(PackedVector2Array([from, to]), r, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND)[0]
