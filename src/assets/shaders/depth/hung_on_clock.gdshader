shader_type canvas_item;
render_mode unshaded, blend_disabled;

// the drawing holds names of tones, see Sheet
uniform vec4 tones[64] : source_color;
uniform bool named = false;
// s the world has gone on
uniform float clock = 0.0;
// texel it hangs from or rocks about
uniform vec2 pivot = vec2(0.0);
uniform float swings = 0.05;
// px it goes to the side and down
uniform vec2 moves = vec2(0.0);
// one swing there and back, and how much of it is over at the start
uniform float seconds = 3.4;
uniform float ahead = 0.0;

void vertex() {
	float turn = TAU * (clock / seconds + ahead);
	float angle = swings * sin(turn);
	VERTEX = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle))) * (VERTEX - pivot) + pivot + round(moves * vec2(sin(turn), cos(turn)));
}

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	if (named) {
		own = tones[int(own.r * 255.0 + 0.5)];
	}
	if (own.a < 0.3) {
		discard;
	}
	COLOR = vec4(own.rgb, 1.0);
}
