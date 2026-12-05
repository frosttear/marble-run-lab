shader_type spatial;
render_mode unshaded, cull_disabled;

varying vec3 world_point;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_point.xz;
	float swell = sin(p.x * 0.18 + p.y * 0.10 - TIME * 0.85);
	float ripple = sin(p.x * 0.41 - p.y * 0.29 + TIME * 1.2);
	float waves = swell * 0.67 + ripple * 0.33;
	float crest = smoothstep(0.72, 0.97, waves);
	float distance_fade = 1.0 - smoothstep(25.0, 145.0, length(VERTEX));
	float sunset = exp(-pow((p.x - 38.0) * 0.034, 2.0)) * smoothstep(0.46, 0.92, waves);
	ALBEDO = mix(vec3(0.035, 0.105, 0.18), vec3(0.10, 0.33, 0.40), waves * 0.36 + 0.36);
	ALBEDO += vec3(0.08, 0.15, 0.18) * crest * distance_fade;
	ALBEDO += vec3(0.20, 0.12, 0.055) * sunset;
}
