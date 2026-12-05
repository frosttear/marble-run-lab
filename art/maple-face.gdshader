shader_type spatial;

uniform sampler2D face_albedo : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 crown_fur : source_color = vec4(0.53, 0.56, 0.62, 1.0);
uniform vec4 cheek_fur : source_color = vec4(0.93, 0.94, 0.96, 1.0);
varying vec3 shell;

void vertex() {
	shell = normalize(VERTEX);
}

void fragment() {
	vec3 p = normalize(shell);
	vec3 fur = mix(cheek_fur.rgb, crown_fur.rgb, smoothstep(-0.18, 1.0, p.y));
	vec2 face_uv = vec2(0.5 + p.x * 0.54, 0.48 - p.y * 0.53);
	vec4 face = texture(face_albedo, face_uv);
	float mask = smoothstep(0.14, 0.46, p.z) * face.a;
	ALBEDO = mix(fur, face.rgb, mask);
	ROUGHNESS = 0.88;
	SPECULAR = 0.20;
}
