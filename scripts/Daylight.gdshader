shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

void fragment() {
	// Diffused light at the top of the staircase, no destination implied.
	float height = smoothstep(0.27, 0.78, 1.0 - UV.y);
	float glow = 1.0 - smoothstep(0.0, 0.60, distance(UV, vec2(0.50, 0.55)));
	vec3 sky = mix(vec3(0.88, 0.39, 0.12), vec3(0.10, 0.24, 0.43), height);
	ALBEDO = sky + vec3(1.0, 0.72, 0.34) * pow(glow, 2.0);
}
