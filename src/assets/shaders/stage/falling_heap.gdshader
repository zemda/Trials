shader_type canvas_item;
// a heap of cloth that falls: its heavy middle leads, the ends come behind

// px the ends may be behind
uniform float room = 64.0;
// px from the middle to an end
uniform float reach = 66.0;
// 0 it lies, 1 it falls
instance uniform float falls = 0.0;

varying float across;
varying vec4 tint;

void vertex() {
	float above = (1.0 - UV.y) * room;
	VERTEX.y -= above;
	UV.y -= above * TEXTURE_PIXEL_SIZE.y;
	across = VERTEX.x / reach;
	tint = COLOR;
}

void fragment() {
	float far = min(abs(across), 1.0);
	float behind = falls * far * (0.9 * room * sqrt(far) + 5.0 * sin(across * 9.0 + TIME * 18.0));
	float from = UV.y + round(behind) * TEXTURE_PIXEL_SIZE.y;
	COLOR = from < 0.0 || from > 1.0 ? vec4(0.0) : texture(TEXTURE, vec2(UV.x, from)) * tint;
}
