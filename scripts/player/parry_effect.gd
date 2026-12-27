# Titre: Effet de parade
# Auteur: ClaudeAI

## Étincelles, hitpause et léger tremblement de caméra lors d'une parade réussie.
extends CPUParticles2D

const HITPAUSE_DURATION := 0.08 ## En secondes réelles.
const HITPAUSE_SCALE := 0.05 ## Vitesse du jeu pendant la hitpause.
const SHAKE_STRENGTH := 6.0


func _init() -> void:
	z_index = 6
	amount = 24
	lifetime = 0.3
	one_shot = true
	explosiveness = 1.0
	spread = 180.0
	gravity = Vector2.ZERO
	initial_velocity_min = 150.0
	initial_velocity_max = 350.0
	damping_min = 400.0
	damping_max = 600.0
	scale_amount_min = 2.0
	scale_amount_max = 5.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 1.0, 0.85))
	ramp.set_color(1, Color(1.0, 0.6, 0.1, 0.0))
	color_ramp = ramp


func play(camera: Camera2D) -> void:
	finished.connect(queue_free)
	restart()
	_hitpause()
	
	var tween := camera.create_tween()
	for i in 3:
		var offset := Vector2.from_angle(randf() * TAU) * SHAKE_STRENGTH * (1.0 - i / 3.0)
		tween.tween_property(camera, "offset", offset, 0.03)
	tween.tween_property(camera, "offset", Vector2.ZERO, 0.03)


func _hitpause() -> void:
	Engine.time_scale = HITPAUSE_SCALE
	# Le timer ignore time_scale, et la remise à 1 ne dépend pas de ce nœud :
	# le jeu ne peut pas rester ralenti si la scène change entre-temps.
	get_tree().create_timer(HITPAUSE_DURATION, true, false, true).timeout.connect(Engine.set_time_scale.bind(1.0))
