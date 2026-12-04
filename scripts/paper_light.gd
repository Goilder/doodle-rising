extends RefCounted

const SOURCE := Vector2(0.79, 0.426)
const TINTS := [Color("#ffe1b3"), Color("#cfd8ff"), Color("#ffd199")]

static var atmosphere_mask: ImageTexture
static var soft_glow: GradientTexture2D


static func atmosphere() -> Texture2D:
	if atmosphere_mask == null:
		# RGB: ореол источника, световые лучи, дымка у горизонта.
		var image := Image.create_empty(120, 192, false, Image.FORMAT_RGBA8)
		for y in image.get_height():
			var down := float(y) / (image.get_height() - 1) - SOURCE.y
			var shaft_fade := smoothstep(-0.02, 0.10, down) * (1.0 - smoothstep(0.22, 0.59, down))
			for x in image.get_width():
				var across := float(x) / (image.get_width() - 1) - SOURCE.x
				var halo := exp(-15.0 * (across * across + down * down * 2.8))
				var slope := across / maxf(0.03, down + 0.038)
				var rays := (_beam(slope, -1.02, 0.20) * 0.48 + _beam(slope, -0.56, 0.10) * 0.68
					+ _beam(slope, -0.24, 0.09) * 0.58 + _beam(slope, 0.09, 0.13) * 0.49
					+ _beam(slope, 0.46, 0.16) * 0.27) * shaft_fade
				var haze := exp(-18.0 * pow(across + 0.15, 2.0) - 48.0 * pow(down - 0.44, 2.0))
				image.set_pixel(x, y, Color(halo, rays, haze))
		atmosphere_mask = ImageTexture.create_from_image(image)
	return atmosphere_mask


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


static func _beam(slope: float, axis: float, spread: float) -> float:
	var distance := (slope - axis) / spread
	return exp(-distance * distance)
