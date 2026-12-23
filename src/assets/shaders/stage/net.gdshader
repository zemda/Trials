shader_type canvas_item;
// its far rope holds, the near one goes down with the weight

const float HANGS = 13.0;
// px, never quite taut and never quite still
const float REST = 2.0;

// where it is lowest and how much, px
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
