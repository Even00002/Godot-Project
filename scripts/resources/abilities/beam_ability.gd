# Titre: Rayons d'énergie
# Auteur: ClaudeAI

class_name BeamAbility
extends AttackAbility

const Beam := preload("res://scripts/enemies/hazards/beam.gd")

@export var beamCount: int = 4
@export_range(0, 360) var spread: float = 360.0 ## Arc covered by the beams (degrees).
@export var angleOffset: float = 0.0
@export var anglePerRepeat: float = 0.0 ## Rotates the pattern at each repeat.
@export var rotationSpeed: float = 0.0 ## Degrees per second while firing.
@export var aimAtPlayer: bool = true
@export var length: float = 500.0
@export var width: float = 30.0
@export var windup: float = 0.8 ## Warning time.
@export var duration: float = 0.4
@export var damage: int = 15 ## Each beam hits at most once.
@export var color: Color = Color(1.0, 0.2, 0.2)


func _execute(boss, iteration: int, damage_multiplier: float) -> void:
	handles_shake = true
	var base: float = deg_to_rad(angleOffset + anglePerRepeat * iteration)
	if aimAtPlayer:
		base += boss.global_position.angle_to_point(boss.player.global_position)
	var full := is_equal_approx(spread, 360.0)
	var step := deg_to_rad(spread) / maxi(1, beamCount if full else beamCount - 1)
	for i in beamCount:
		var beam := Beam.new()
		beam.setup(self, boss, roundi(damage * damage_multiplier))
		boss.get_parent().get_parent().add_child(beam)
		beam.global_position = boss.global_position
		beam.rotation = base + step * i - (0.0 if full else deg_to_rad(spread) / 2.0)
	await wait(boss, windup)
	_shake()
	await wait(boss, duration)
