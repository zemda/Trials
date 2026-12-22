shader_type canvas_item;
// sparks and flakes of soot on their way up from the fire, they hang wherever he looks and never leave their place while the world stands

uniform float clock = 0.0;
// px per second
uniform vec2 drift = vec2(-26.0, -58.0);
// comes again after this, bigger than any view
uniform vec2 box = vec2(900.0, 560.0);
uniform vec4 spark : source_color = vec4(0.72, 0.42, 0.15, 1.0);
uniform vec4 ember : source_color = vec4(0.38, 0.17, 0.06, 1.0);
uniform vec4 soot : source_color = vec4(0.05, 0.04, 0.035, 1.0);
// how many of them are burnt out
uniform float cold = 0.3;

varying flat vec4 tone;

void vertex() {
	vec2 from = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	vec2 middle = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	vec4 luck = INSTANCE_CUSTOM;
	float quick = 0.45 + 1.1 * luck.x * luck.x;
	float bend = clock * (0.7 + 1.5 * luck.y) + luck.z * TAU;
	vec2 speed = drift * quick + vec2(cos(bend), sin(bend * 0.7) * 0.4) * 15.0;
	vec2 at = from + drift * quick * clock + vec2(sin(bend), -cos(bend * 0.7) * 0.6) * 15.0 / (0.7 + 1.5 * luck.y);
	at = middle + mod(at - middle + box * 0.5, box) - box * 0.5;
	bool burnt = luck.w < cold;
	vec2 way = normalize(speed);
	vec2 size = burnt ? vec2(1.0 + luck.x, 1.0 + luck.z) : vec2(0.6, 1.0 + 1.6 * quick);
	float turn = burnt ? bend : 0.0;
	vec2 corner = VERTEX * size;
	VERTEX = (burnt ? mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * corner : vec2(-way.y, way.x) * corner.x + way * corner.y) + floor(at) - from;
	tone = burnt ? soot : mix(ember, spark, step(0.62, luck.y));
}

void fragment() {
	COLOR = tone;
}
