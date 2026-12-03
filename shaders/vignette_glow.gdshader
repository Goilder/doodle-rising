shader_type canvas_item;
render_mode unshaded, blend_mix;

void fragment() {
	vec2 uv = SCREEN_UV;
	float rim = smoothstep(0.28, 0.82, distance(uv, vec2(0.50, 0.44)));
	COLOR = vec4(vec3(0.086, 0.094, 0.151), rim * 0.34);
}
