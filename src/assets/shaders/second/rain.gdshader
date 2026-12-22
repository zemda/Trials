shader_type canvas_item;
render_mode skip_vertex_transform, blend_mix;

// seconds of world time, so the drops stand when the world does
uniform float clock = 0.0;
// 0 hangs in short strokes, 1 falls in long ones
uniform float flow : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tone : source_color = vec4(0.62, 0.7, 0.76, 0.5);
uniform float slant = 0.22;

const int DEPTHS = 3;
const float SCROLL[3] = {1.0, 0.72, 0.5};
const float SPEED[3] = {620.0, 430.0, 290.0};
const float HANGING[3] = {4.0, 3.0, 2.0};
const float FALLING[3] = {30.0, 20.0, 12.0};
const float SHINE[3] = {1.0, 0.55, 0.32};
const float COLUMN[3] = {13.0, 9.0, 7.0};

varying vec2 world;
varying flat vec2 cam;
varying flat vec2 ndc_scale;

void vertex() {
	mat4 to_world = inverse(SCREEN_MATRIX * CANVAS_MATRIX);
	world = (to_world * vec4(UV * 2.0 - 1.0, 0.0, 1.0)).xy;
	cam = (to_world * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	ndc_scale = vec2(length(to_world[0].xy), length(to_world[1].xy));
	VERTEX = world;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float drops(int i, vec2 q) {
	q.x += floor(q.y * slant);
	float column = floor(q.x / COLUMN[i]);
	float h = hash(vec2(column, 3.1 + float(i)));
	if (q.x != column * COLUMN[i] + floor(h * (COLUMN[i] - 1.0))) {
		return 0.0;
	}
	float period = 90.0 + floor(h * 110.0);
	float above = mod(floor(clock * SPEED[i] * (0.85 + 0.3 * h) + h * 997.0) - q.y, period);
	float len = mix(HANGING[i], FALLING[i], flow);
	return step(above, len) * (1.0 - 0.7 * flow * above / len) * SHINE[i];
}

void fragment() {
	vec2 per_fragment = ndc_scale * 2.0 * SCREEN_PIXEL_SIZE;
	vec2 dir = sign(vec2(dFdx(world.x), dFdy(world.y)));
	vec2 signed_step = per_fragment * dir;
	vec2 centre = round((FRAGCOORD.xy - (world - cam) / signed_step) * 2.0) * 0.5;
	vec2 from_cam = (FRAGCOORD.xy - centre) * signed_step;

	float light = 0.0;
	for (int i = 0; i < DEPTHS; i++) {
		light = max(light, drops(i, floor(from_cam + cam * SCROLL[i])));
	}
	COLOR = vec4(tone.rgb, tone.a * light);
}
