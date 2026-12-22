shader_type canvas_item;
render_mode skip_vertex_transform, unshaded, blend_add;
// the light of the lamp in the rain. It turns, but the drops in it stand as long as he does

uniform float clock = 0.0;
uniform vec2 lamp;
uniform float heading;
uniform float power = 0.0;
uniform vec3 shine : source_color = vec3(1.0, 0.88, 0.58);

const float LONG = 640.0;
const float MOUTH = 16.0;
const float SPREAD = 0.125;

varying vec2 world;
varying flat vec2 beam_way;

void vertex() {
	vec2 way = vec2(cos(heading), sin(heading));
	beam_way = way;
	float along = UV.x * LONG;
	world = lamp + way * along + vec2(-way.y, way.x) * (UV.y * 2.0 - 1.0) * (MOUTH + 2.0 + SPREAD * along);
	VERTEX = world;
}

float bayer(vec2 at) {
	vec2 near = floor(mod(at, 4.0));
	vec2 wide = floor(near * 0.5);
	return fract(wide.x * 0.5 + wide.y * wide.y * 0.75) * 0.25 + fract(near.x * 0.5 + near.y * near.y * 0.75) + 0.03125;
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 at = floor(world) + 0.5;
	float along = dot(at - lamp, beam_way);
	float across = abs(dot(at - lamp, vec2(-beam_way.y, beam_way.x))) / (MOUTH + SPREAD * max(along, 0.0));
	float light = smoothstep(1.0, 0.55, across) * (0.72 + 0.28 * smoothstep(0.4, 0.1, across)) * exp(-along / 460.0) * smoothstep(LONG, LONG - 160.0, along) * step(0.0, along);
	if (light <= 0.0) {
		discard;
	}
	float haze = floor(light * 9.0 + bayer(at)) / 9.0;
	float column = floor(at.x / 4.0);
	float fall = at.y - clock * (430.0 + 190.0 * hash(vec2(column, 1.0))) + 90.0 * hash(vec2(column, 5.0));
	float drop = step(0.70, hash(vec2(column, floor(fall / 38.0)))) * step(fract(fall / 38.0), 0.17) * step(mod(at.x - 0.5, 4.0), 0.5);
	COLOR = vec4(shine * (0.40 * haze + 0.62 * drop * sqrt(light)), power);
}
