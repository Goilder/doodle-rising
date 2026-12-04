shader_type canvas_item;
render_mode unshaded;

uniform bool cinematic = false;
uniform vec3 light_tint = vec3(1.0, 0.88, 0.70);

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec4 pigment = COLOR;
	float light_mask = smoothstep(0.29, 0.69, dot(pigment.rgb, vec3(0.30, 0.58, 0.12)));
	float rim = smoothstep(0.0, 0.85, length((local_pos - vec2(0.0, -7.0)) / vec2(43.0, 60.0)));
	float front = clamp(0.52 - local_pos.x * 0.009 - local_pos.y * 0.004, 0.0, 1.0);
	vec3 paper = pigment.rgb + vec3(0.15, 0.10, 0.07) * rim * front * light_mask;
	if (cinematic) {
		float key = smoothstep(-0.15, 0.81, (local_pos.x - local_pos.y) / 58.0);
		float shade = 0.20 * (1.0 - key);
		paper = mix(paper, paper * vec3(0.54, 0.62, 0.81), shade);
		paper = mix(paper, light_tint, key * light_mask * 0.18);
		paper += rim * key * light_mask * light_tint * 0.095;
	}
	COLOR = vec4(paper, pigment.a);
}
