shader_type spatial;
render_mode unshaded, shadows_disabled;
void fragment() {
	ALBEDO = vec3(0.005, 0.002, 0.009);
	ALPHA = 0.76 * (1.0 - smoothstep(0.05, 0.5, distance(UV, vec2(0.5))));
}
