shader_type canvas_item;
render_mode unshaded;

uniform vec4 limbs;
uniform vec4 upper_body;
uniform vec3 scarf_flow;
uniform vec4 eyes = vec4(0.624, 0.235, 0.780, 0.206);
uniform vec4 paw_zone = vec4(0.91, 0.40, 0.24, 0.25);

const float DRAW_PADDING = 1.24;
varying vec4 tint;

float influence(vec2 uv, vec2 center, vec2 reach) {
	vec2 local = (uv - center) / reach;
	return 1.0 - smoothstep(0.06, 1.0, dot(local, local));
}

float eyelid(vec2 uv, vec2 center) {
	vec2 local = uv - center;
	float height = min(abs(local.y) / 0.050, 1.0);
	float compressed = local.y / (0.21 + 0.79 * height);
	return (compressed - local.y) * (1.0 - smoothstep(0.016, 0.041, abs(local.x)));
}

void vertex() {
	// Give silhouettes room to move past the edges of the original texture.
	VERTEX *= DRAW_PADDING;
	tint = COLOR;
}

void fragment() {
	vec2 uv = (UV - vec2(0.5)) * DRAW_PADDING + vec2(0.5);
	float paw = influence(uv, paw_zone.xy, paw_zone.zw)
		* smoothstep(paw_zone.x - paw_zone.z * 0.46, paw_zone.x + paw_zone.z * 0.17, uv.x);
	float front_foot = influence(uv, vec2(0.85, 0.77), vec2(0.30, 0.24));
	float rear_foot = influence(uv, vec2(0.34, 0.91), vec2(0.25, 0.22));
	float head = (1.0 - smoothstep(0.34, 0.52, uv.y)) * smoothstep(0.26, 0.53, uv.x);
	float ear = influence(uv, vec2(0.26, 0.35), vec2(0.22, 0.15));
	float bag = influence(uv, vec2(0.43, 0.70), vec2(0.21, 0.19));
	float tail = (1.0 - smoothstep(0.09, 0.43, uv.x)) * smoothstep(0.41, 0.51, uv.y)
		* (1.0 - smoothstep(0.64, 0.78, uv.y));
	float flutter = sin(scarf_flow.z - uv.x * 11.0) * scarf_flow.y;
	vec2 offset = limbs.xy * paw;
	offset.x += upper_body.z * bag;
	offset.y += limbs.z * front_foot + limbs.w * rear_foot + upper_body.x * head
		+ upper_body.y * ear + (scarf_flow.x + flutter) * tail;
	vec2 sample_uv = uv - offset;
	if (upper_body.w > 0.0) {
		sample_uv.y += (eyelid(sample_uv, eyes.xy) + eyelid(sample_uv, eyes.zw)) * upper_body.w;
	}
	vec2 inside = step(vec2(0.0), sample_uv) * step(sample_uv, vec2(1.0));
	COLOR = texture(TEXTURE, clamp(sample_uv, vec2(0.0), vec2(1.0))) * tint * (inside.x * inside.y);
}
