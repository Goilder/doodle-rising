shader_type canvas_item;
render_mode unshaded;

uniform sampler2D illustration : source_color, filter_linear, repeat_disable;
uniform vec2 card_size = vec2(580.0, 360.0);
uniform vec2 cover = vec2(1.0, 1.0);
uniform vec3 ink : source_color = vec3(0.10, 0.16, 0.14);
uniform bool locked = false;

void fragment() {
	vec2 offset = (vec2(1.0) - cover) * vec2(0.5, 0.68);
	vec3 art = texture(illustration, offset + UV * cover).rgb;
	if (locked) {
		float tone = dot(art, vec3(0.22, 0.68, 0.10));
		art = mix(art, vec3(tone), 0.42);
	}
	float shade = 0.05 + smoothstep(0.39, 0.98, UV.y) * 0.83;
	vec2 corner = abs((UV - vec2(0.5)) * card_size) - (card_size * 0.5 - vec2(23.0));
	float radius = length(max(corner, vec2(0.0))) + min(max(corner.x, corner.y), 0.0) - 23.0;
	COLOR = vec4(mix(art, ink, shade), 1.0 - smoothstep(-1.0, 1.0, radius));
}
