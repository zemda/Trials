shader_type canvas_item;
render_mode unshaded, blend_disabled;

// s the room has gone on
uniform float clock = 0.0;
// how many hang beside each other, and the texel in its cell each hangs from
uniform float cells = 13.0;
uniform vec2 pivot = vec2(29.0, 6.0);
uniform float swings = 0.16;
uniform float seconds = 1.3;

void fragment() {
	vec2 texel = UV / TEXTURE_PIXEL_SIZE;
	float wide = 1.0 / (TEXTURE_PIXEL_SIZE.x * cells);
	float cell = floor(texel.x / wide);
	vec2 own = floor(vec2(texel.x - cell * wide, texel.y)) + 0.5;
	if (own.y > pivot.y) {
		float pace = seconds * (1.0 + 0.09 * sin(cell * 2.4));
		float angle = swings * sin(TAU * clock / pace);
		// the lower, the further aside, never up or down: what kills ends where it is drawn
		own.x = floor(own.x - (own.y - pivot.y) * angle) + 0.5;
	}
	vec4 tone = own.x < 0.0 || own.x > wide ? vec4(0.0) : texture(TEXTURE, (vec2(cell * wide, 0.0) + own) * TEXTURE_PIXEL_SIZE);
	if (tone.a < 0.3) {
		discard;
	}
	COLOR = vec4(tone.rgb, 1.0);
}
