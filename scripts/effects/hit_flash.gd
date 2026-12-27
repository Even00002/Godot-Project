# Titre: Flash de dégâts
# Auteur: ClaudeAI

class_name HitFlash
extends RefCounted

const SHADER := preload("res://shaders/hit_flash.gdshader")


static func flash(sprites: Array, color: Color = Color.WHITE) -> void:
	for sprite: CanvasItem in sprites:
		var mat := sprite.material as ShaderMaterial
		if mat == null:
			mat = ShaderMaterial.new() # Un matériau par sprite : chacun flashe seul.
			mat.shader = SHADER
			sprite.material = mat
		mat.set_shader_parameter(&"flash_color", color)
		mat.set_shader_parameter(&"amount", 0.85)
		sprite.create_tween().tween_property(mat, "shader_parameter/amount", 0.0, 0.18)
