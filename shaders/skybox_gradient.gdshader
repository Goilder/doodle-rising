shader_type canvas_item;
render_mode unshaded;

uniform float drift = 1.0;
uniform bool daylight = false;
uniform vec3 biome_tint = vec3(1.0, 1.0, 1.0);

float hash_cell(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec3 ink = mix(vec3(0.137, 0.157, 0.227), vec3(0.258, 0.282, 0.371), smoothstep(0.02, 0.76, uv.y));
	ink = mix(ink, vec3(0.347, 0.333, 0.408), smoothstep(0.33, 1.0, uv.y));
	vec2 halo = (uv - vec2(0.79, 0.42)) * vec2(1.0, 1.15);
	ink += vec3(0.28, 0.150, 0.106) * exp(-dot(halo, halo) * 7.5);
	vec2 horizon = (uv - vec2(0.40, 0.92)) * vec2(0.76, 2.4);
	ink += vec3(0.13, 0.090, 0.070) * exp(-dot(horizon, horizon) * 5.0);

	vec2 grid = uv * vec2(21.0, 37.0) + vec2(TIME * 0.055 * drift, 0.0);
	vec2 cell = floor(grid);
	float seed = hash_cell(cell);
	vec2 shift = vec2(seed, hash_cell(cell + 17.0)) * 0.66 + 0.17;
	float star = (1.0 - smoothstep(0.015, 0.092, length(fract(grid) - shift))) * step(0.92, seed);
	ink += star * vec3(0.47, 0.37, 0.32) * (0.50 + 0.18 * sin(seed * 71.0 + TIME * 0.85 * drift));
	ink += (hash_cell(floor(FRAGCOORD.xy)) - 0.5) * 0.012;
	if (daylight) {
		vec3 paper = mix(vec3(0.74, 0.82, 0.90), vec3(0.96, 0.88, 0.79), smoothstep(0.12, 0.94, uv.y));
		paper = mix(paper, vec3(0.90, 0.84, 0.91), exp(-dot(halo, halo) * 5.0) * 0.52);
		paper += vec3(0.09, 0.07, 0.045) * exp(-dot(halo, halo) * 9.0);
		paper += (hash_cell(floor(FRAGCOORD.xy)) - 0.5) * 0.010;
		COLOR = vec4(paper * mix(vec3(1.0), biome_tint, 0.30), 1.0);
	} else {
		COLOR = vec4(ink * biome_tint, 1.0);
	}
}
