shader_type spatial;

uniform vec4 silver : source_color = vec4(0.76, 0.73, 0.69, 1.0);
uniform vec4 charcoal : source_color = vec4(0.18, 0.16, 0.18, 1.0);
uniform float head = 0.0;
varying vec3 shell;

void vertex() {
	shell = normalize(VERTEX);
}

void fragment() {
	vec3 p = normalize(shell);
	float waves = p.y * 14.0 + sin(p.z * 4.6) * 1.55 + cos(p.x * 5.0) * 0.85;
	float forehead = abs(p.x) * 23.0 - p.y * 4.0 + sin(p.y * 12.0) * 0.5;
	float cheeks = p.y * 23.0 - abs(p.x) * 4.0;
	float mask = smoothstep(0.33, 0.57, sin(waves));
	float face = smoothstep(0.32, 0.67, p.z) * head;
	float face_mark = mix(sin(cheeks), cos(forehead), smoothstep(0.17, 0.50, p.y));
	float front_stripes = smoothstep(0.49, 0.67, face_mark);
	front_stripes *= max(smoothstep(0.12, 0.25, abs(p.x)), smoothstep(0.21, 0.46, p.y));
	front_stripes *= smoothstep(-0.44, -0.15, p.y);
	mask = mix(mask, front_stripes, face);
	ALBEDO = mix(silver.rgb, charcoal.rgb, mask * 0.94);
	ROUGHNESS = 0.91;
}
