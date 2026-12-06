shader_type spatial;

uniform vec4 silver : source_color = vec4(0.66, 0.63, 0.60, 1.0);
uniform vec4 charcoal : source_color = vec4(0.20, 0.18, 0.18, 1.0);
uniform sampler2D face_albedo : source_color, filter_linear_mipmap, repeat_disable;
uniform bool face = false;
varying vec3 shell;

void vertex() {
	shell = normalize(VERTEX);
}

void fragment() {
	vec3 p = normalize(shell);
	// Bend the bands around the flanks into the curls of a classic tabby.
	vec2 flank = p.zy - vec2(-0.20, -0.10);
	float radial = length(flank);
	float twist = atan(flank.y, flank.x + 0.0001);
	float side_pattern = radial * 19.5 + sin(twist * 2.0 + radial * 4.0) * 1.70;
	float back_pattern = p.y * 14.5 + sin(p.z * 5.6) * 1.90 + cos(p.x * 5.0) * 0.95;
	float pattern = mix(back_pattern, side_pattern, smoothstep(0.32, 0.83, abs(p.x)));
	float wisps = 0.09 * sin(p.x * 156.0 + p.z * 73.0) * sin(p.y * 89.0 - p.z * 51.0);
	float bands = smoothstep(-0.08, 0.57, sin(pattern) + wisps);
	vec3 fur = mix(silver.rgb, charcoal.rgb, bands * 0.92) * (1.0 + wisps * 0.28);

	if (face) {
		vec2 face_uv = vec2(0.5 + p.x * 0.50, 0.50 - p.y * 0.48);
		vec4 face_color = texture(face_albedo, face_uv);
		float mask = smoothstep(0.24, 0.63, p.z) * face_color.a;
		fur = mix(fur, face_color.rgb, mask);
	}

	ALBEDO = fur;
	ROUGHNESS = 0.91;
	SPECULAR = 0.22;
}
