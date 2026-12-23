shader_type canvas_item;

// the acid of the stomach from its bed to a hand over its face: translucent, darkest at the bed, the froth on it drifts

uniform sampler2D noise : repeat_enable, filter_linear;
uniform sampler2D body : source_color, filter_nearest;
uniform sampler2D froth : source_color, repeat_enable, filter_nearest;
uniform vec4 crest : source_color;
uniform vec4 bite : source_color;
uniform vec4 glint : source_color;
// px
instance uniform vec2 extent = vec2(640.0, 72.0);
instance uniform float deep = 56.0;
instance uniform float drift = 0.0;
// 0 lies still, 1 runs
instance uniform float swell = 0.0;
// 0 lies or hangs, 1 is halfway down
instance uniform float falls = 0.0;

float hash(float at) {
	return fract(sin(at * 12.9898) * 43758.5453);
}

void fragment() {
	vec2 at = floor(UV * extent);
	float high = extent.y - 1.0 - at.y;
	float run = at.x - floor(drift);
	float slow = texture(noise, vec2(run / 420.0, high / 60.0 + TIME * 0.02)).r;
	float fast = texture(noise, vec2(run / 260.0 + TIME * 0.01, high / 26.0 - TIME * 0.03)).r;
	float wave = (1.3 + 1.3 * swell) * (sin(run * 0.05 + TIME * 1.9) + 0.6 * sin(run * 0.13 - TIME * 2.6));
	// it comes down in threads, longer and fewer the faster it falls
	float strand = hash(floor(at.x / 2.0));
	float thread = texture(noise, vec2(at.x / 26.0, high / 700.0 + TIME * 0.3)).r + 0.3 * (strand - 0.5);
	float top = deep * (1.0 - falls * clamp(1.4 * (0.9 - thread) - 0.5 * strand, 0.0, 0.85));
	float low = deep * falls * 0.85 * hash(floor(at.x / 2.0) + 31.0);
	float under = floor(top + wave) - high;
	vec4 foam = texture(froth, vec2(run / 240.0, (10.5 + under) / 16.0));
	foam.a *= step(abs(under + 3.0), 8.0) * step(falls, 0.1);

	if (under > 0.0) {
		float tone = clamp(under / deep * 0.9 + (slow - 0.5) * 0.3 + (fast - 0.5) * 0.12, 0.01, 0.99);
		COLOR = texture(body, vec2(tone, 0.5));
		// light lies on it in threads, fewer the deeper they are
		COLOR = mix(COLOR, glint, step(abs(fast - 0.5), 0.02 - 0.016 * under / deep) * 0.5 * (1.0 - under / deep));
		COLOR = mix(COLOR, crest, under <= 1.0 ? 0.9 : under <= 2.0 ? 0.35 : 0.0);
		COLOR.a *= step(low, high) * step(falls * 0.56, thread) * (1.0 - 0.35 * falls);
	} else if (falls < 0.1) {
		// it fizzes
		float cell = floor(at.x / 6.0);
		float age = TIME * (0.8 + hash(cell)) + hash(cell + 7.0);
		float seed = hash(cell + floor(age) * 3.7);
		float leap = 4.0 * fract(age) * (1.0 - fract(age)) * (3.0 + 9.0 * seed);
		bool drop = seed > 0.55 && floor(leap) == -under && at.x - cell * 6.0 == floor(seed * 6.0);
		COLOR = drop ? (seed > 0.88 ? bite : crest) : vec4(0.0);
	} else {
		COLOR = vec4(0.0);
	}
	COLOR = mix(COLOR, vec4(foam.rgb, 1.0), foam.a);
}
