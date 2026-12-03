shader_type canvas_item;
render_mode unshaded;

varying vec2 local_pos;

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec4 pigment = COLOR;
	float light_mask = smoothstep(0.29, 0.69, dot(pigment.rgb, vec3(0.30, 0.58, 0.12)));
	float rim = smoothstep(0.0, 0.85, length((local_pos - vec2(0.0, -7.0)) / vec2(43.0, 60.0)));
	float front = clamp(0.52 - local_pos.x * 0.009 - local_pos.y * 0.004, 0.0, 1.0);
	COLOR = vec4(pigment.rgb + vec3(0.15, 0.10, 0.07) * rim * front * light_mask, pigment.a);
}
