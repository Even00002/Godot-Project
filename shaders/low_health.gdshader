shader_type canvas_item;

uniform float strength : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float edge = smoothstep(0.25, 0.75, distance(UV, vec2(0.5)));
	float pulse = 0.7 + 0.3 * sin(TIME * 6.0);
	COLOR = vec4(0.8, 0.0, 0.0, edge * pulse * strength);
}
