shader_type canvas_item;
render_mode unshaded;

uniform float drift = 1.0;
uniform int quality = 0;
uniform bool daylight = false;
uniform bool cinematic = false;
uniform float flight_focus = 0.0;
uniform sampler2D light_mask : filter_linear, repeat_disable;
uniform vec3 biome_tint = vec3(1.0, 1.0, 1.0);
uniform vec3 light_tint = vec3(1.0, 0.88, 0.70);

float hash_cell(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec2 halo = (uv - vec2(0.79, 0.42)) * vec2(1.0, 1.15);
	float halo_distance = dot(halo, halo);
	vec3 sky;
	if (daylight) {
		vec3 paper = mix(vec3(0.74, 0.82, 0.90), vec3(0.96, 0.88, 0.79), smoothstep(0.12, 0.94, uv.y));
		paper = mix(paper, vec3(0.90, 0.84, 0.91), exp(-halo_distance * 5.0) * 0.52);
		paper += vec3(0.09, 0.07, 0.045) * exp(-halo_distance * 9.0);
		sky = paper * mix(vec3(1.0), biome_tint, 0.30);
	} else {
		vec3 ink = mix(vec3(0.137, 0.157, 0.227), vec3(0.258, 0.282, 0.371), smoothstep(0.02, 0.76, uv.y));
		ink = mix(ink, vec3(0.347, 0.333, 0.408), smoothstep(0.33, 1.0, uv.y));
		ink += vec3(0.28, 0.150, 0.106) * exp(-halo_distance * 7.5);
		vec2 horizon = (uv - vec2(0.40, 0.92)) * vec2(0.76, 2.4);
		ink += vec3(0.13, 0.090, 0.070) * exp(-dot(horizon, horizon) * 5.0);
		vec2 grid = uv * vec2(21.0, 37.0) + vec2(TIME * 0.055 * drift, 0.0);
		vec2 cell = floor(grid);
		float seed = hash_cell(cell);
		vec2 shift = vec2(seed, hash_cell(cell + 17.0)) * 0.66 + 0.17;
		float star = (1.0 - smoothstep(0.015, 0.092, length(fract(grid) - shift))) * step(0.92, seed);
		ink += star * vec3(0.47, 0.37, 0.32) * (0.50 + 0.18 * sin(seed * 71.0 + TIME * 0.85 * drift));
		sky = ink * biome_tint;
	}
	if (quality == 0) {
		sky += light_tint * exp(-halo_distance * 12.0) * 0.025;
	}
	if (quality != 2) {
		sky += (hash_cell(floor(FRAGCOORD.xy)) - 0.5) * 0.012;
	}
	float rim = smoothstep(0.25, 0.78, length((uv - vec2(0.50, 0.44)) * vec2(1.0, 0.90)));
	sky = mix(sky, daylight ? vec3(0.39, 0.47, 0.62) : vec3(0.086, 0.094, 0.151), rim * 0.27);
	if (cinematic) {
		vec3 light = texture(light_mask, uv).rgb * mix(1.0, 0.66, flight_focus);
		if (daylight) {
			float diffusion = light.r * 0.24 + light.g * 0.36 + light.b * 0.11;
			sky = mix(sky * (1.0 - rim * 0.16), light_tint, diffusion);
			sky += light_tint * light.g * 0.094;
		} else {
			sky = sky * (1.0 - rim * 0.21) + light_tint * (light.r * 0.18 + light.g * 0.31 + light.b * 0.083);
		}
	}
	float corridor = smoothstep(0.06, 0.46, min(uv.x, 1.0 - uv.x));
	vec3 backdrop = daylight ? vec3(0.45, 0.50, 0.56) : vec3(0.084, 0.103, 0.162);
	sky = mix(sky, backdrop, flight_focus * (0.13 + corridor * 0.15));
	COLOR = vec4(sky, 1.0);
}
