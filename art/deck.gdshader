shader_type spatial;

uniform vec4 deck : source_color = vec4(0.2, 0.3, 0.4, 1.0);
uniform int surface_kind = 0;
varying vec3 world_point;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 panel_size = surface_kind == 0 ? vec2(1.55, 2.0) :
		(surface_kind == 1 ? vec2(1.55, 2.15) : vec2(1.55, 1.65));
	vec2 tile = world_point.xz / panel_size;
	if (surface_kind == 3) {
		tile = world_point.xz / vec2(16.0, 0.68);
	} else {
		tile.y += mod(floor(tile.x), 2.0) * 0.5;
	}
	vec2 edge = abs(fract(tile) - 0.5);
	vec2 aa = max(fwidth(tile), vec2(0.001));
	float joint = max(smoothstep(0.475 - aa.x, 0.485 + aa.x, edge.x),
		smoothstep(0.475 - aa.y, 0.485 + aa.y, edge.y));
	float panel = fract(sin(dot(floor(tile), vec2(12.9898, 78.233))) * 437.58);
	float surface = 0.89 + panel * 0.085;
	if (surface_kind == 6) {
		float grain = sin(world_point.z * 13.1 + sin(world_point.x * 6.7)) *
			sin(world_point.x * 17.8 - world_point.z * 2.6);
		surface += grain * 0.037;
	}
	if (surface_kind == 3) {
		surface += sin(world_point.z * 52.0 + sin(world_point.x * 2.4)) * 0.025;
	}
	ALBEDO = deck.rgb * mix(surface, 0.78, joint);
	ROUGHNESS = surface_kind == 7 ? 0.24 : (surface_kind == 1 ? 0.46 : 0.72);
}
