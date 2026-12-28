shader_type canvas_item;

// Colore l'iris (gris) : le blanc et le contour noir ne changent pas.
uniform vec4 iris_color : source_color = vec4(0.25, 0.15, 0.05, 1.0);

void fragment() {
	float white = smoothstep(0.85, 0.95, min(COLOR.r, min(COLOR.g, COLOR.b)));
	float light = dot(COLOR.rgb, vec3(0.299, 0.587, 0.114));
	vec3 tinted = iris_color.rgb * min(light / 0.8, 1.0);
	COLOR.rgb = mix(tinted, COLOR.rgb, white);
}
