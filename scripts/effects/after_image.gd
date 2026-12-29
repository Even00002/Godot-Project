# Titre: Traînée d'attaque
# Auteur: ClaudeAI

## Images rémanentes de un ou plusieurs sprites pendant une durée.
## Enfant de l'attaquant : disparaît avec lui et se met en pause avec le jeu.
extends Node

const INTERVAL := 0.03
const FADE := 0.2

var sources: Array = []
var container: Node
var color: Color
var time_left: float = 0.0
var _delay: float = 0.0


static func start(owner: Node, sprites: Array, duration: float, tint: Color, target: Node) -> void:
	if sprites.is_empty() or duration <= 0.0 or tint.a <= 0.0:
		return
	var trail = load("res://scripts/effects/after_image.gd").new()
	trail.sources = sprites
	trail.time_left = duration
	trail.color = tint
	trail.container = target
	owner.add_child(trail)


func _physics_process(delta: float) -> void:
	time_left -= delta
	_delay -= delta
	if _delay <= 0.0:
		_delay = INTERVAL
		for sprite in sources:
			if is_instance_valid(sprite) and sprite.is_visible_in_tree() and sprite.texture != null:
				_spawn(sprite)
	if time_left <= 0.0:
		queue_free()


func _spawn(sprite: Sprite2D) -> void:
	var ghost: Sprite2D = sprite.duplicate()
	var mat := ShaderMaterial.new()
	mat.shader = HitFlash.SHADER
	mat.set_shader_parameter(&"flash_color", color)
	mat.set_shader_parameter(&"amount", 0.8)
	ghost.material = mat
	ghost.z_index = 0
	container.add_child(ghost)
	ghost.global_transform = sprite.global_transform
	ghost.modulate = Color(1, 1, 1, color.a)
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, FADE)
	tween.tween_callback(ghost.queue_free)
