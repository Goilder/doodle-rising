shader_type canvas_item;
render_mode unshaded;

uniform vec3 destination_tint = vec3(0.72, 0.93, 0.88);
uniform bool animated = true;

void fragment() {
	vec4 paper = COLOR;
	// Limit the destination tint to the cool pigments inside the doorway.
	float cool = smoothstep(0.035, 0.24, max(paper.g, paper.b) - paper.r);
	float center = 1.0 - smoothstep(0.17, 0.32, abs(UV.x - 0.5));
	float pulse = animated ? 0.11 + 0.07 * sin(TIME * 2.4 - UV.y * 6.0) : 0.11;
	paper.rgb = mix(paper.rgb, destination_tint, cool * center * (0.17 + pulse));
	COLOR = paper;
}
