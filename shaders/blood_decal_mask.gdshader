shader_type canvas_item;

uniform sampler2D source_texture;
uniform vec2 source_texture_size;
uniform vec2 source_texture_scale;
uniform vec2 decal_position;
uniform vec2 decal_scale;
uniform vec2 blood_texture_size;

void fragment() {
	vec4 blood = texture(TEXTURE, UV);
	vec2 local_position = decal_position * source_texture_scale;
	local_position += (UV - vec2(0.5)) * blood_texture_size * decal_scale * source_texture_scale;
	vec2 source_uv = local_position / source_texture_size + vec2(0.5);
	if (source_uv.x < 0.0 || source_uv.x > 1.0 || source_uv.y < 0.0 || source_uv.y > 1.0) {
		discard;
	}
	if (texture(source_texture, source_uv).a < 0.999) {
		discard;
	}
	COLOR = blood;
}
