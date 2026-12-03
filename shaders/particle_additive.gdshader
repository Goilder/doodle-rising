shader_type canvas_item;
render_mode unshaded, blend_add;

void fragment() {
	vec2 p = abs(UV - vec2(0.5));
	float mask = 1.0 - smoothstep(0.15, 0.48, p.x + p.y);
	COLOR *= vec4(1.0, 1.0, 1.0, mask);
}
