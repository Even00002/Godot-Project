# Titre: Cinematic
# Auteur: ClaudeAI

extends Node

var _tween: Tween


func shake(strength: float, duration: float) -> void:
	if not Settings.screen_shake or strength <= 0.0 or duration <= 0.0:
		return
	var camera := get_viewport().get_camera_2d()
	if camera == null:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var base_offset := camera.offset
	var steps := maxi(2, roundi(duration / 0.03))
	_tween = camera.create_tween()
	for index in steps:
		var target := base_offset + Vector2(randf_range(-strength, strength), randf_range(-strength, strength))
		_tween.tween_property(camera, "offset", target, duration / steps)
	_tween.tween_property(camera, "offset", base_offset, 0.03)


func freeze_frame() -> void:
	if not Settings.screen_shake:
		return
	var previous_scale := Engine.time_scale
	Engine.time_scale = 0.05
	await get_tree().process_frame
	if Engine.time_scale == 0.05:
		Engine.time_scale = previous_scale
