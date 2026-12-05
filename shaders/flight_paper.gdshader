shader_type canvas_item;
render_mode unshaded;

uniform sampler2D illustration : source_color, filter_linear, repeat_disable;
uniform vec2 cover = vec2(1.0);
uniform float ascent = 0.0;
uniform vec2 mist_heights = vec2(-0.05, 0.62);
uniform vec3 sunlight = vec3(1.0, 0.86, 0.72);
uniform vec3 haze = vec3(0.61, 0.57, 0.54);
uniform bool daylight = true;
uniform bool mist_enabled = true;
uniform bool cinematic = false;
uniform bool interface_backdrop = false;

float mist_at(vec2 point) {
	return 1.0 - smoothstep(0.0, 1.0, dot(point, point));
}

void fragment() {
	vec2 uv = UV;
	// Frame the lower rooftops at the start, then gradually look toward the upper sky.
	vec2 window = cover * mix(0.89, 0.79, ascent);
	vec2 origin = (vec2(1.0) - window) * vec2(0.5, mix(0.96, 0.07, ascent));
	vec3 pigment = texture(illustration, origin + uv * window).rgb;
	float luminance = dot(pigment, vec3(0.22, 0.68, 0.10));
	vec3 paper = mix(vec3(luminance), pigment, daylight ? 0.93 : 0.88);
	if (!daylight) {
		paper = paper * vec3(0.69, 0.73, 0.82) + vec3(0.035, 0.035, 0.048);
	}
	float corridor = 1.0 - smoothstep(0.13, 0.43, abs(uv.x - 0.5));
	paper = mix(paper, haze, 0.06 + corridor * (0.18 + ascent * 0.045));
	if (mist_enabled) {
		float distant = mist_at((uv - vec2(0.18, mist_heights.x)) * vec2(1.67, 8.0));
		float near = mist_at((uv - vec2(0.87, mist_heights.y)) * vec2(2.30, 6.0));
		vec3 vapor = mix(haze, sunlight, daylight ? 0.63 : 0.29);
		paper = mix(paper, vapor, (distant * 0.10 + near * 0.13) * (1.0 - corridor * 0.55));
	}
	if (cinematic) {
		float diffusion = mist_at((uv - vec2(0.73, 0.40 + ascent * 0.15)) * vec2(2.5, 2.2));
		paper = mix(paper, sunlight, diffusion * (daylight ? 0.085 : 0.065));
	}
	if (interface_backdrop) {
		vec3 wash = daylight ? vec3(0.96, 0.90, 0.82) : vec3(0.09, 0.14, 0.15);
		float amount = daylight ? 0.16 + corridor * 0.25 : 0.28 + corridor * 0.28;
		paper = mix(paper, wash, amount);
	}
	COLOR = vec4(paper, 1.0);
}
