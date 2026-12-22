shader_type canvas_item;

// seconds of air
uniform float clock = 0.0;
// px per second
uniform vec2 fall = vec2(110.0, 620.0);
uniform float unlike = 0.3;
// comes again after this, bigger than any view
uniform vec2 box = vec2(900.0, 560.0);
uniform vec4 tone : source_color = vec4(0.53, 0.66, 0.56, 0.6);

varying float along;

void vertex() {
	vec2 from = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	vec2 middle = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	vec2 at = from + fall * clock * (1.0 + unlike * (INSTANCE_CUSTOM.x - 0.5));
	at = middle + mod(at - middle + box * 0.5, box) - box * 0.5;
	along = UV.y;
	VERTEX.x += VERTEX.y * fall.x / fall.y;
	VERTEX += floor(at) - from;
}

void fragment() {
	COLOR = vec4(tone.rgb * (0.55 + 0.45 * step(0.4, along)), tone.a);
}
