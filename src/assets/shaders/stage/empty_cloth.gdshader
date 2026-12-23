shader_type canvas_item;
// cloth nobody is in any more: every strand of it drops for itself, the middle first

uniform float falls = 620.0;
// s from the middle to 60 px beside it
uniform float spreads = 0.35;
instance uniform float since = 0.0;

varying float across;
varying vec4 tint;

void vertex() {
	across = VERTEX.x;
	tint = COLOR;
}

void fragment() {
	float alone = max(since - spreads * abs(across) / 60.0, 0.0);
	float down = 0.5 * falls * alone * alone * TEXTURE_PIXEL_SIZE.y;
	vec2 from = vec2(UV.x, UV.y - down);
	from.x += sin(from.y * 21.0 + since * 11.0) * 3.0 * min(down * 2.0, 1.0) * TEXTURE_PIXEL_SIZE.x;
	COLOR = from.y < 0.0 ? vec4(0.0) : texture(TEXTURE, from) * tint;
}
