shader_type canvas_item;

const float HANGS = 13.0;
const float REST = 2.0;

instance uniform vec2 low = vec2(120.0, 0.0);
instance uniform float wide = 240.0;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float share = at.x < low.x ? at.x / low.x : (wide - at.x) / (wide - low.x);
	float loose = 4.0 * at.x * (wide - at.x) / (wide * wide);
	float down = low.y * share + (REST + 0.6 * sin(TIME * 1.1 + at.x * 0.03)) * loose;
	COLOR = texture(TEXTURE, vec2(UV.x, at.y / (1.0 + down / HANGS) * TEXTURE_PIXEL_SIZE.y));
}
