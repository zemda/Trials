shader_type canvas_item;
render_mode skip_vertex_transform, blend_add;

// The look of a mask: gold light in the dust of the halls. MaskLook draws its parts and the lines around them, here they only get their shine.

// where it comes from, in the px of the look
instance uniform vec2 source = vec2(0.0, -56.0);
// more blue than this and it is a line
instance uniform float is_line = 0.35;
// px after which a third of it is left over what is left of it everywhere
uniform vec2 reach = vec2(230.0, 0.52);
// how bright the lines around it are
uniform float line = 0.42;
// px of a field with one mote in it
uniform vec2 dusty = vec2(26.0, 17.0);

varying vec2 world;
varying vec4 tint;
varying flat mat2 back;
varying flat vec2 origin;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	back = inverse(mat2(MODEL_MATRIX[0].xy, MODEL_MATRIX[1].xy));
	origin = MODEL_MATRIX[3].xy;
	tint = COLOR;
	VERTEX = world;
}

float dice(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

float streak(float y) {
	float i = floor(y);
	float f = fract(y);
	return mix(dice(i), dice(i + 1.0), f * f * (3.0 - 2.0 * f));
}

float mote(vec2 p) {
	vec2 at = p + vec2(TIME * 5.0, sin(TIME * 0.4 + floor(p.x / dusty.x)) * 3.0 - TIME * 1.5);
	vec2 cell = floor(at / dusty);
	float n = dice(cell.x + cell.y * 57.0);
	vec2 seat = vec2(n, dice(n * 91.7)) * (dusty - 2.0) + 1.0;
	vec2 off = abs(floor(at - cell * dusty) - floor(seat));
	return step(off.x + off.y, 0.5) * smoothstep(0.35, 1.0, sin(TIME * (0.6 + n) + n * 40.0));
}

void fragment() {
	vec2 cell = floor(world) + 0.5;
	vec2 at = back * (cell - origin) - source;
	float deep = max(at.x, 0.0);
	float near = exp(-deep / reach.x);
	float y = at.y / (1.0 + deep / 170.0);
	float rays = 0.62 * streak(y * 0.16 + sin(TIME * 0.11) * 1.5) + 0.38 * streak(y * 0.47 - TIME * 0.09 + 9.0);
	float core = exp(-abs(at.y) / (7.0 + deep * 0.22)) * exp(-deep / 85.0);
	float shine = mix(reach.y, 1.0, near) * (0.72 + 0.5 * rays) + 0.85 * core;
	if (tint.b > is_line) {
		shine = line * mix(0.6, 1.0, near) * smoothstep(2.0, 30.0, at.x);
	} else {
		shine += 0.5 * mote(cell);
	}
	vec3 spent = tint.rgb * vec3(0.96, 0.84, 1.0);
	vec3 hot = mix(tint.rgb, vec3(1.0), 0.25);
	COLOR = vec4(mix(spent, hot, min(near + core, 1.0)), tint.a * shine);
}
