shader_type spatial;
varying vec3 world_pos;
varying vec3 world_normal;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool floor_tiles = false;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment() {
	vec3 axis = abs(world_normal);
	vec2 uv = axis.y > 0.6 ? world_pos.xz : vec2(axis.x > 0.6 ? world_pos.z : world_pos.x, world_pos.y);
	float broad = texture(grain, uv * 0.26).r;
	float fine = texture(grain, uv * 1.7).r;
	float wet = smoothstep(0.47, 0.65, broad * 0.8 + fine * 0.2);
	vec3 stone = mix(vec3(0.26, 0.29, 0.34), vec3(0.39, 0.39, 0.41), smoothstep(0.25, 0.73, broad));
	ALBEDO = stone * COLOR.rgb * (0.78 + fine * 0.33);
	ROUGHNESS = floor_tiles ? mix(0.78, 0.19, wet) : 0.82;
	SPECULAR = 0.38;
}
