shader_type spatial;

uniform vec4 deck : source_color = vec4(0.2, 0.3, 0.4, 1.0);
uniform int surface_kind = 0;
varying vec3 world_point;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 panel_size = surface_kind == 0 ? vec2(0.52, 3.8) :
		(surface_kind == 1 ? vec2(1.26, 2.0) : vec2(1.55, 1.65));
	vec2 tile = world_point.xz / panel_size;
	tile.y += mod(floor(tile.x), 2.0) * 0.5;
	vec2 edge = abs(fract(tile) - 0.5);
	vec2 aa = max(fwidth(tile), vec2(0.001));
	float joint = max(smoothstep(0.475 - aa.x, 0.485 + aa.x, edge.x),
		smoothstep(0.475 - aa.y, 0.485 + aa.y, edge.y));
	float panel = fract(sin(dot(floor(tile), vec2(12.9898, 78.233))) * 437.58);
	float grain = sin(tile.x * 27.0 + sin(world_point.z * 0.68) * 0.65);
	float surface = 0.80 + panel * 0.23 + (surface_kind == 0 ? grain * 0.044 : 0.0);
	ALBEDO = deck.rgb * mix(surface, 0.56, joint);
	ROUGHNESS = surface_kind == 1 ? 0.46 : 0.72;
}
