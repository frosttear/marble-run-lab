shader_type spatial;

uniform vec4 base_color : source_color = vec4(1.0);
uniform int course_theme = 0;
varying vec3 local_point;

void vertex() {
	local_point = VERTEX;
}

void fragment() {
	vec3 p = local_point;
	float detail = 0.0;
	float roughness = 0.56;
	if (course_theme == 0) {
		vec2 cell = abs(fract(vec2(p.x + p.z, p.y) * 3.0) - 0.5);
		detail = -0.16 * smoothstep(0.43, 0.50, max(cell.x, cell.y));
	} else if (course_theme == 1) {
		float stripe = sin((p.x + p.y + p.z * 0.25) * 18.0);
		detail = -0.32 * smoothstep(0.40, 0.66, stripe);
	} else if (course_theme == 2) {
		detail = 0.16 * sin(p.y * 20.0 + (p.x + p.z) * 3.8);
		roughness = 0.29;
	} else if (course_theme == 3) {
		float grain = p.y * 43.0 + p.z * 23.0 + sin(p.x * 5.0) * 1.7;
		detail = -0.22 * smoothstep(0.18, 0.9, sin(grain));
		roughness = 0.82;
	} else if (course_theme == 4) {
		float fabric = sin((p.x + p.z) * 18.0);
		detail = 0.25 * smoothstep(-0.18, 0.18, fabric);
		roughness = 0.88;
	} else if (course_theme == 5) {
		float frost = sin(p.x * 25.0 + p.y * 32.0) * sin(p.z * 21.0 - p.y * 29.0);
		detail = 0.33 * smoothstep(0.10, 0.88, frost);
		roughness = 0.31;
	} else {
		float rib = sin(p.y * 22.0 + (p.x + p.z) * 0.8);
		detail = -0.22 * smoothstep(0.40, 0.78, rib);
		roughness = 0.43;
		METALLIC = 0.26;
	}
	ALBEDO = mix(base_color.rgb, vec3(1.0), max(0.0, detail)) * (1.0 + min(0.0, detail));
	ROUGHNESS = roughness;
}
