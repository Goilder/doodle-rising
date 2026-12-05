extends RefCounted

static var soft_glow: GradientTexture2D


static func gradient() -> Texture2D:
	if soft_glow == null:
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.39, 0.72, 1.0])
		fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.72), Color(1, 1, 1, 0.24), Color(1, 1, 1, 0)])
		soft_glow = GradientTexture2D.new()
		soft_glow.gradient = fade
		soft_glow.width = 64
		soft_glow.height = 64
		soft_glow.fill = GradientTexture2D.FILL_RADIAL
		soft_glow.fill_from = Vector2(0.5, 0.5)
		soft_glow.fill_to = Vector2(1.0, 0.5)
	return soft_glow
