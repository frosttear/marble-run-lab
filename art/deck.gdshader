shader_type spatial;

uniform vec4 deck : source_color = vec4(0.2, 0.3, 0.4, 1.0);
varying vec3 world_point;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 tile = world_point.xz / vec2(1.1, 2.6);
	tile.y += mod(floor(tile.x), 2.0) * 0.5;
	vec2 edge = abs(fract(tile) - 0.5);
	vec2 aa = max(fwidth(tile), vec2(0.001));
	float joint = max(smoothstep(0.475 - aa.x, 0.485 + aa.x, edge.x),
		smoothstep(0.475 - aa.y, 0.485 + aa.y, edge.y));
	float panel = fract(sin(dot(floor(tile), vec2(12.9898, 78.233))) * 437.58);
	ALBEDO = deck.rgb * mix(0.74 + panel * 0.24, 0.54, joint);
	ROUGHNESS = 0.57;
}
