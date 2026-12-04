shader_type sky;

uniform vec4 zenith : source_color;
uniform vec4 horizon : source_color;
uniform vec4 nadir : source_color;
uniform vec4 cloud_tint : source_color;
uniform float night = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1, 0)), f.x),
		mix(hash(cell + vec2(0, 1)), hash(cell + vec2(1, 1)), f.x), f.y);
}

float cloud_noise(vec2 p) {
	return value_noise(p) * 0.58 + value_noise(p * 2.1) * 0.26
		+ value_noise(p * 4.2) * 0.11 + value_noise(p * 8.2) * 0.05;
}

void sky() {
	float elevation = EYEDIR.y;
	vec3 light = mix(horizon.rgb, zenith.rgb, smoothstep(-0.10, 0.72, elevation));
	vec3 dark = mix(horizon.rgb, nadir.rgb, smoothstep(0.0, 0.76, -elevation));
	vec3 shade = mix(dark, light, smoothstep(-0.14, 0.05, elevation));

	if (!AT_CUBEMAP_PASS) {
		// Project a flat cloud deck onto view rays, with a fade at the horizon.
		vec2 drift = vec2(0.2, -0.1);
		vec2 above = EYEDIR.xz * 1.4 / max(elevation + 0.12, 0.11) + drift;
		vec2 below = EYEDIR.xz * 1.1 / max(-elevation + 0.17, 0.16) - drift;
		float upper_cloud = smoothstep(0.48, 0.72, cloud_noise(above)) * smoothstep(-0.03, 0.20, elevation);
		float lower_cloud = smoothstep(0.39, 0.76, cloud_noise(below)) * smoothstep(0.02, 0.25, -elevation);
		shade = mix(shade, cloud_tint.rgb, upper_cloud * mix(0.55, 0.17, night) + lower_cloud * 0.54);

		vec2 star_grid = SKY_COORDS * vec2(510.0, 250.0);
		float seed = hash(floor(star_grid));
		float star = (1.0 - smoothstep(0.04, 0.20, length(fract(star_grid) - 0.5)))
			* step(0.981, seed) * smoothstep(0.07, 0.28, elevation);
		shade += star * night * vec3(0.64, 0.74, 0.96);
	}
	COLOR = shade;
}
