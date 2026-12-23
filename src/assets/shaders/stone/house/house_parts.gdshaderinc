// What stands in her house. A place is x, y of the world and px behind the play plane.
// Every pixel follows the way of the eye through it, the eye passes the play plane at 1 of its way.

#include "res://assets/shaders/stone/gaze_edge.gdshaderinc"

uniform vec2 view_center;
// px the eye is in front of the play plane
uniform float eye = 640.0;

group_uniforms House;
// from left to right: left edge, roof, floor, px it is deep. The last one lies outside
uniform vec4 halls[10];
uniform int hall_count = 0;
// x of one of them, px from one to the next, px thick, 1 2 4 8 for the rows that stand
uniform vec4 columns[10];
// 0 relief, 1 the inlaid picture, 2 shields, 3 bare
uniform int walls[10];
// px behind the play plane of the first row, and from one row to the next
uniform vec2 rows = vec2(170.0, 270.0);
// px of a coffer in the roof, how deep it is and how wide the beams are
uniform vec3 coffers = vec3(104.0, 26.0, 22.0);
// which hall is full of water
uniform int flooded = -1;
uniform sampler2D marble : filter_linear_mipmap, repeat_enable;
// how the back wall is worked: red and green are the way it faces, blue is its shade, from 128 on it is bronze. Its foot is on the floor
uniform sampler2D wall : filter_linear, repeat_enable;
// px of the world one of its texels covers
uniform float wall_grain = 2.7;
// px over the floor between which snakes are cut into it
uniform vec2 snakes = vec2(0.0);
// light stone let into dark, and where it lies on its wall: left, top, px of the world a texel covers
uniform sampler2D inlay : filter_linear, repeat_disable, hint_default_transparent;
uniform vec3 inlay_lies = vec3(0.0, 0.0, 1.66);
// whoever stands in the water: px of the world a texel covers, rows, px behind the play plane of the first, from one to the next
uniform sampler2D crowd : filter_nearest, repeat_enable, hint_default_transparent;
uniform vec4 crowded = vec4(1.4, 0.0, 90.0, 230.0);
// a slab on a broken column: left, top, right, bottom
uniform vec4 ledges[2];
uniform vec3 ledge_column = vec3(56.0, 27.0, 116.0);
// a hunt cut into the flank of a fallen stair, right behind where he walks: left, top, px it is thick
uniform sampler2D hunt : filter_nearest, repeat_disable, hint_default_transparent;
uniform vec3 hunt_lies = vec3(0.0);
// three snakes wound round each other: x, px behind the play plane, px thick
uniform vec3 coil = vec3(0.0);
// a column that broke: x, px behind the play plane, px of it that still stand. The rest lies before it, turned into the depth
uniform vec3 broken = vec3(0.0);
uniform vec2 fell = vec2(0.64, 0.77);
// a round niche in a back wall: x, px to its side, px up to where its dome begins
uniform vec3 niche = vec3(0.0);

group_uniforms Light;
uniform vec2 eyes;
// where he looks, from -1 to 1 while he turns
uniform float side = 1.0;
uniform vec3 his : source_color = vec3(0.74, 0.78, 0.86);
// her eyes, and from where to where their light lies
uniform vec4 her = vec4(5016.0, -200.0, 736.0, 5016.0);
// how far her lids are open
uniform float gold = 0.0;
uniform vec3 hers : source_color = vec3(1.0, 0.70, 0.27);
// how far the morning has come
uniform float dawn = 0.0;
uniform vec3 morning : source_color = vec3(0.62, 0.58, 0.61);
uniform vec3 night : source_color = vec3(0.012, 0.015, 0.028);
uniform vec3 starry : source_color = vec3(0.16, 0.195, 0.30);
// what lies far off drowns in it
uniform vec3 haze : source_color = vec3(0.034, 0.044, 0.078);
// s that what stirs behind his back has been stirring
uniform float stirs = 0.0;
// px the column of snakes has wound itself up
uniform float wound = 0.0;
group_uniforms;

// first and last hall the eye can look into from here
varying flat ivec2 span;
// y of the floors under the ledges
varying flat vec2 feet;

const float FLUTES = 16.0;
const float NOTHING = 1e5;
const float FAR_OUT = 9e4;
// px of whoever stands in the water that are under it
const float UNDER_WATER = 21.0;
const vec3 BRONZE = vec3(0.185, 0.17, 0.135);

const int BACK = 0;
const int ROOF = 1;
const int FLOOR = 2;
const int SIDE = 3;
const int ROUND = 4;
const int FIGURE = 5;
const int STEPS = 6;
const int OUTSIDE = 7;

struct Seen {
	float way;
	vec3 at;
	vec3 n;
	int what;
	int hall;
	// how much light gets there
	float own;
	// of what light it throws back, less than 0 if the marble tells
	vec3 stone;
	vec2 uv;
};

vec3 place(vec2 from, vec2 along, float way) {
	return vec3(from + along * way, (way - 1.0) * eye);
}

#include "res://assets/shaders/parts/hash.gdshaderinc"

int hall_among(ivec2 some, float x) {
	int i = some.x;
	for (int k = some.x + 1; k <= some.y; k++) {
		i += x >= halls[k].x ? 1 : 0;
	}
	return i;
}

int hall_of(float x) {
	return hall_among(span, x);
}

// what of his light lies on that pixel of the view, however deep it goes
float seen_by_him(vec2 pixel) {
	return looked_at(pixel - eyes, side);
}

vec3 worked(vec2 rg) {
	vec2 way = rg * 255.0 / 127.0 - 1.0;
	return vec3(way, -sqrt(max(1.0 - dot(way, way), 0.0)));
}

// the way to a round thing that stands there, or nothing
float to_round(vec2 from, vec2 along, vec2 stands, float r) {
	vec2 o = vec2(from.x, -eye) - stands;
	vec2 d = vec2(along.x, eye);
	float a = dot(d, d);
	float b = dot(o, d);
	float c = b * b - a * (dot(o, o) - r * r);
	return c <= 0.0 ? NOTHING : (-b - sqrt(c)) / a;
}

// px a column is thick at that height over its foot, tall is all of it
float girth(float h, float tall, float r) {
	float shaft = r * (1.0 - 0.13 * clamp(h / tall, 0.0, 1.0));
	float foot = h < 0.22 * r ? r * 1.42 : h < 0.74 * r ? r + r * 0.36 * sqrt(max(1.0 - pow((h - 0.47 * r) / (0.27 * r), 2.0), 0.0)) : 0.0;
	float up = tall - h;
	float head = up < 0.42 * r ? r * 1.5 : up < 1.1 * r ? r * mix(1.34, 0.9, smoothstep(0.42 * r, 1.1 * r, up)) : 0.0;
	return max(shaft, max(foot, head));
}

bool column_at(vec2 from, vec2 along, vec2 stands, float thick, float foot, float top, float start, inout Seen seen) {
	float at = 1.0 + stands.y / eye;
	float tall = foot - top;
	float h = foot - from.y - along.y * at;
	float reach = thick * 1.6 / eye;
	if (abs(from.x + along.x * at - stands.x) > thick * 1.6 * at || h < -thick || h > tall + thick || at + reach < start || at - reach > seen.way) {
		return false;
	}
	float r = girth(h, tall, thick);
	float way = to_round(from, along, stands, r);
	if (way < start || way > seen.way) {
		return false;
	}
	vec3 there = place(from, along, way);
	vec2 round_it = (there.xz - stands) / r;
	float turn = atan(round_it.x, -round_it.y);
	float slope = clamp((girth(h + 0.9, tall, thick) - girth(h - 0.9, tall, thick)) / 1.8, -1.6, 1.6);
	seen.uv = vec2(turn * thick + stands.x * 1.7 + stands.y, there.y + stands.x * 0.9);
	seen.own = 1.0;
	if (h > 0.8 * thick && tall - h > 1.15 * thick) {
		// flutes too narrow to be seen are none
		float across = fract(turn * FLUTES / TAU) - 0.5;
		turn -= across * 1.9 * step(abs(across), 0.44) * smoothstep(1.2, 3.6, thick * TAU / FLUTES / at);
		seen.own = 0.66 + 0.34 * smoothstep(0.06, 0.4, abs(across));
	}
	seen.way = way;
	seen.at = there;
	seen.n = normalize(vec3(sin(turn), slope, -cos(turn)));
	seen.what = ROUND;
	seen.stone = vec3(-1.0);
	return true;
}

// a piece of a column that lies on the ground, from a on along its middle
void drum_at(vec2 from, vec2 along, vec3 a, vec2 way_on, float long_, float r, float start, inout Seen seen) {
	vec3 u = vec3(way_on.x, 0.0, way_on.y);
	vec3 o = vec3(from, -eye) - a;
	vec3 d = vec3(along, eye);
	float o_on = dot(o, u);
	float d_on = dot(d, u);
	vec3 p = o - o_on * u;
	vec3 q = d - d_on * u;
	float s = dot(q, q);
	float b = dot(p, q);
	float c = b * b - s * (dot(p, p) - r * r);
	if (c <= 0.0) {
		return;
	}
	float way = (-b - sqrt(c)) / s;
	float on = o_on + way * d_on;
	bool end = on < 0.0 || on > long_;
	if (end) {
		way = ((on < 0.0 ? 0.0 : long_) - o_on) / d_on;
	}
	vec3 off = p + q * way;
	float far = dot(off, off);
	if (far > r * r + 0.1 || way < start || way > seen.way) {
		return;
	}
	float turn = atan(dot(off, vec3(-u.z, 0.0, u.x)), -off.y);
	seen.way = way;
	seen.at = place(from, along, way);
	seen.stone = vec3(-1.0);
	seen.hall = hall_of(seen.at.x);
	if (end) {
		seen.n = normalize(u * -sign(d_on) + 0.13 * vec3(sin(off.y * 0.21), sin(off.x * 0.19 + off.y * 0.23), 0.0));
		seen.what = SIDE;
		seen.uv = off.xy + a.x;
		seen.own = 0.9;
		return;
	}
	float across = fract(turn * FLUTES / TAU) - 0.5;
	float lean = turn - across * 1.9 * step(abs(across), 0.44);
	seen.n = normalize(vec3(-u.z, 0.0, u.x) * sin(lean) + vec3(0.0, -cos(lean), 0.0));
	seen.what = ROUND;
	seen.uv = vec2(turn * r, on + a.x);
	seen.own = (0.66 + 0.34 * smoothstep(0.06, 0.4, abs(across))) * smoothstep(-0.2, 3.0, min(on, long_ - on));
}

void ruin_at(vec2 from, vec2 along, float thick, float foot, float top, float start, inout Seen seen) {
	Seen whole = seen;
	const vec3 CUT = vec3(-0.30, -0.90, -0.32);
	vec3 middle = vec3(broken.x, foot - broken.z, broken.y);
	if (column_at(from, along, broken.xy, thick, foot, top, start, whole) && dot(whole.at - middle, CUT) + 2.0 * sin(whole.at.x * 0.6) < 0.0) {
		seen = whole;
	} else {
		float way = dot(middle - vec3(from, -eye), CUT) / dot(vec3(along, eye), CUT);
		vec3 there = place(from, along, way);
		if (way > start && way < seen.way && length(there.xz - broken.xy) < thick * 0.97) {
			seen.way = way;
			seen.at = there;
			seen.n = normalize(CUT + 0.25 * vec3(sin(there.x * 0.5 + there.y * 0.3), sin(there.x * 0.23), sin(there.y * 0.7)));
			seen.what = SIDE;
			seen.stone = vec3(-1.0);
			seen.uv = there.xy;
			seen.own = 0.9;
		}
	}
	vec3 at = vec3(broken.x + thick * 1.6, foot - thick * 0.9, broken.y - 6.0);
	vec3 on = vec3(fell.x, 0.0, fell.y);
	drum_at(from, along, at, fell, 74.0, thick * 0.92, start, seen);
	drum_at(from, along, at + on * 79.0 + vec3(3.0, 1.0, -2.0), normalize(fell + vec2(0.05, -0.05)), 66.0, thick * 0.89, start, seen);
	drum_at(from, along, at + on * 156.0 + vec3(6.0, 6.0 - thick * 0.5, 0.0), normalize(fell + vec2(0.16, -0.12)), 17.0, thick * 1.42, start, seen);
}

// its column stands in the middle under it: px behind the play plane, px thick, and px the slab is deep
void ledge_at(vec2 from, vec2 along, vec4 slab, float foot, float start, inout Seen seen) {
	vec2 near_by = from.x + along.x * vec2(1.0, 1.0 + ledge_column.z / eye);
	if (max(near_by.x, near_by.y) < slab.x || min(near_by.x, near_by.y) > slab.z) {
		return;
	}
	float middle = (slab.x + slab.z) * 0.5;
	column_at(from, along, vec2(middle, ledge_column.x), ledge_column.y, foot, slab.w, start, seen);
	// nothing of it shows beside the ledge he stands on
	float beside = from.x + along.x;
	vec2 faces = (slab.yw - from.y) / along.y;
	float near = min(faces.x, faces.y);
	float way = max(near, max(start, 1.0));
	if (beside < slab.x || beside > slab.z || way > min(max(faces.x, faces.y), 1.0 + ledge_column.z / eye) || way > seen.way) {
		return;
	}
	seen.way = way;
	seen.at = place(from, along, way);
	seen.n = way == near ? vec3(0.0, -sign(along.y), 0.0) : vec3(0.0, 0.0, -1.0);
	seen.what = SIDE;
	seen.own = way == near && along.y < 0.0 ? 0.6 : 1.0;
	seen.stone = vec3(-1.0);
	seen.uv = seen.at.zy + seen.at.x;
	seen.hall = hall_of(middle);
}

void coil_at(vec2 from, vec2 along, float start, inout Seen seen) {
	float way = to_round(from, along, coil.xy, coil.z);
	if (way < start || way > seen.way) {
		return;
	}
	vec3 there = place(from, along, way);
	float around = atan((there.x - coil.x) / coil.z, -(there.z - coil.y) / coil.z);
	float high = coil.z * 0.92;
	float strand = (there.y + wound) / high + around * 3.0 / TAU;
	strand += 0.13 * sin(there.y * 0.021 + around * 1.7) + 0.07 * sin(there.y * 0.057 - around * 2.3);
	float across = fract(strand) - 0.5;
	float which = mod(floor(strand), 3.0);
	// from the side they bulge
	float off = abs((from.x - coil.x) * eye + (eye + coil.y) * along.x) / length(vec2(along.x, eye));
	if (off > coil.z * (0.82 + 0.18 * sqrt(max(1.0 - 4.0 * across * across, 0.0)))) {
		return;
	}
	float lean = across * 2.8;
	vec2 scale = vec2((around * coil.z - there.y * 0.4) / 8.0, across * high / 6.4);
	scale.x += 0.5 * mod(floor(scale.y), 2.0);
	vec2 cell = fract(scale) - 0.5;
	seen.way = way;
	seen.at = there;
	seen.n = normalize(vec3(sin(around) * cos(lean) + cell.x * 0.42, sin(lean) + cell.y * 0.35, -cos(around) * cos(lean)));
	seen.what = ROUND;
	seen.own = smoothstep(0.5, 0.32, abs(across)) * (0.66 + 0.34 * smoothstep(0.55, 0.2, length(cell)));
	seen.stone = BRONZE * (0.62 + 0.26 * which) * mix(1.0, 0.55, step(0.5, fract(scale.x / 7.0 + which * 0.3)) * step(abs(scale.y), 1.3));
}

void crowd_at(vec2 from, vec2 along, float row, float start, float free, inout Seen seen) {
	float z = crowded.z + crowded.w * row;
	float way = 1.0 + z / eye;
	if (way < start || way > seen.way) {
		return;
	}
	vec3 there = place(from, along, way);
	vec4 hall = halls[flooded];
	vec2 size = vec2(textureSize(crowd, 0));
	float over = hall.z + UNDER_WATER - there.y;
	if (over > size.y * crowded.x || there.y > hall.z || there.x < hall.x + 30.0 || there.x > halls[flooded + 1].x - 30.0) {
		return;
	}
	vec2 texel = vec2((there.x + row * 317.0) / crowded.x, size.y - over / crowded.x);
	// they sway where he does not look
	texel.x += free * sin(stirs * 0.8 + there.x * 0.031 + row) * over * 0.055;
	vec4 stone = textureLod(crowd, texel / size, 0.0);
	if (stone.a < 0.5) {
		return;
	}
	seen.way = way;
	seen.at = there;
	seen.n = worked(stone.rg);
	seen.what = FIGURE;
	seen.own = min(stone.b * 255.0 / 120.0, 1.0);
	seen.stone = vec3(0.19, 0.19, 0.185);
}

vec4 hunt_texel(vec2 at) {
	return textureLod(hunt, (at - hunt_lies.xy) / vec2(textureSize(hunt, 0)), 0.0);
}

// its face, and in its arches how thick it is
void hunt_at(vec2 from, vec2 along, float start, inout Seen seen) {
	vec2 inside = (from + along * start - hunt_lies.xy) / vec2(textureSize(hunt, 0));
	if (any(lessThan(inside, vec2(-0.1))) || any(greaterThan(inside, vec2(1.1)))) {
		return;
	}
	for (float deep = 0.0; deep <= 1.0; deep += 0.125) {
		vec3 there = place(from, along, 1.0 + hunt_lies.z * deep / eye);
		float way = 1.0 + there.z / eye;
		if (way < start || way > seen.way) {
			continue;
		}
		vec4 stone = hunt_texel(there.xy);
		if (stone.a < 0.5) {
			continue;
		}
		seen.way = way;
		seen.at = there;
		seen.what = FIGURE;
		seen.stone = (0.10 + 0.13 * textureLod(marble, there.xy / 512.0, 0.0).rgb);
		if (deep == 0.0) {
			seen.n = worked(stone.rg);
			seen.own = stone.b;
		} else {
			vec2 open = vec2(hunt_texel(there.xy - vec2(9.0, 0.0)).a - hunt_texel(there.xy + vec2(9.0, 0.0)).a, hunt_texel(there.xy - vec2(0.0, 9.0)).a - hunt_texel(there.xy + vec2(0.0, 9.0)).a);
			seen.n = normalize(vec3(open, -0.25));
			seen.own = 0.8 - 0.45 * deep;
		}
		return;
	}
}

void roof_at(vec2 from, vec2 along, inout Seen seen) {
	vec2 low = floor(seen.at.xz / coffers.x) * coffers.x + coffers.z * 0.5;
	vec2 high = low + coffers.x - coffers.z;
	float roof = halls[seen.hall].y;
	seen.n = vec3(0.0, 1.0, 0.0);
	seen.own = 0.8;
	if (all(greaterThan(seen.at.xz, low)) && all(lessThan(seen.at.xz, high))) {
		// up into the coffer, to its bottom or to one of its sides
		float up = (roof - coffers.y - from.y) / along.y;
		float to_side = abs(along.x) > 0.001 ? ((along.x > 0.0 ? high.x : low.x) - from.x) / along.x : NOTHING;
		float to_back = 1.0 + high.y / eye;
		float way = min(up, min(to_side, to_back));
		seen.way = way;
		seen.at = place(from, along, way);
		seen.n = way == up ? vec3(0.0, 1.0, 0.0) : way == to_side ? vec3(-sign(along.x), 0.0, 0.0) : vec3(0.0, 0.0, -1.0);
		seen.own = way == up ? 0.35 : 1.0 - 0.6 * clamp((roof - seen.at.y) / coffers.y, 0.0, 1.0);
	}
	seen.uv = seen.at.xz + seen.at.y;
}

// round and hollow bronze, hung one over the gap of two
void shields_at(inout Seen seen) {
	const vec2 APART = vec2(156.0, 118.0);
	vec2 at = vec2(seen.at.x, halls[seen.hall].z - 60.0 - seen.at.y) / APART;
	at.x += 0.5 * mod(floor(at.y), 2.0);
	vec2 cell = floor(at);
	float r = 34.0 + 13.0 * hash(cell + 21.0);
	vec2 off = (fract(at) - 0.5) * APART - (vec2(hash(cell + 31.0), hash(cell + 37.0)) - 0.5) * vec2(46.0, 18.0);
	float d = length(off);
	float gone = hash(cell + 3.0);
	seen.own *= 0.55;
	if (gone < 0.34 || cell.y < 0.0 || cell.y > 1.0) {
		return;
	}
	seen.own *= 1.0 - 0.6 * smoothstep(r + 7.0, r - 2.0, length(off + vec2(3.0, -5.0)));
	if (d > r) {
		return;
	}
	vec2 out_ = off / max(d, 0.001);
	float dome = d < r * 0.80 ? d / r * 0.62 : d < r * 0.86 ? -0.7 : d < r * 0.95 ? 0.1 : 0.85;
	float around = atan(off.y, off.x);
	// a sign on each: rays, rings, or nothing
	float sign_ = gone < 0.55 ? 0.32 * sign(sin(around * 8.0)) * step(d, r * 0.7) * step(r * 0.2, d) : gone < 0.8 ? 0.5 * sin(d * 1.1) * step(d, r * 0.72) : 0.0;
	vec2 hangs = (vec2(hash(cell + 7.0), hash(cell + 11.0)) - 0.5) * 0.36;
	seen.n = normalize(vec3(out_ * (dome + sign_ * 0.4) + hangs, -1.0));
	seen.own = (d > r * 0.80 && d < r * 0.86 ? 0.5 : 1.0) * (0.75 + 0.25 * hash(cell));
	seen.stone = BRONZE * (0.35 + 0.4 * hash(cell + 5.0));
}

void niche_at(vec2 from, vec2 along, inout Seen seen) {
	float bottom = halls[seen.hall].z - niche.z;
	vec2 off = vec2(seen.at.x - niche.x, bottom - seen.at.y);
	float past = off.y > 0.0 ? length(off) - niche.y : abs(off.x) - niche.y;
	if (past > 0.0) {
		if (past < 34.0) {
			vec2 out_ = off.y > 0.0 ? normalize(vec2(off.x, -off.y)) : vec2(sign(off.x), 0.0);
			seen.n = normalize(vec3(out_ * (past < 5.0 ? -0.6 : past > 26.0 ? 0.7 : sin(past * 0.6) * 0.4), -1.0));
			seen.own = 1.0;
		}
		return;
	}
	float back = halls[seen.hall].w;
	bool dome = off.y > 0.0;
	vec3 o = vec3(from.x - niche.x, dome ? from.y - bottom : 0.0, -eye - back);
	vec3 d = vec3(along.x, dome ? along.y : 0.0, eye);
	float a = dot(d, d);
	float b = dot(o, d);
	float way = (-b + sqrt(max(b * b - a * (dot(o, o) - niche.y * niche.y), 0.0))) / a;
	vec3 there = place(from, along, way);
	if (dome && there.y > bottom) {
		o.y = 0.0;
		d.y = 0.0;
		a = dot(d, d);
		b = dot(o, d);
		way = (-b + sqrt(max(b * b - a * (dot(o, o) - niche.y * niche.y), 0.0))) / a;
		there = place(from, along, way);
		dome = false;
	}
	vec3 n = (there - vec3(niche.x, dome ? bottom : there.y, back)) / niche.y;
	float turn = atan(n.x, n.z);
	seen.own = 0.8;
	if (dome) {
		// coffers that get smaller towards the top
		float up = asin(clamp(-n.y, 0.0, 1.0));
		vec2 cell = vec2(turn * 14.0 / PI, up * 5.7 * (1.0 + 0.3 * up));
		vec2 f = fract(cell) - 0.5;
		float out_ = max(abs(f.x), abs(f.y));
		vec2 rim = step(vec2(out_ - 0.001), abs(f)) * sign(f) * step(0.24, out_) * step(out_, 0.36);
		n += vec3(-0.9 * rim.x, 0.9 * rim.y, 0.0);
		seen.own = out_ < 0.24 ? 0.42 : 0.9;
	} else {
		float flat_ = abs(fract(turn * 9.0 / PI) - 0.5);
		n.x += 0.5 * smoothstep(0.36, 0.42, flat_) * (1.0 - smoothstep(0.42, 0.48, flat_)) * sign(fract(turn * 9.0 / PI) - 0.5);
	}
	seen.way = way;
	seen.at = there;
	seen.n = -normalize(n);
	seen.uv = vec2(turn * niche.y, there.y);
}

void back_at(vec2 from, vec2 along, float free, inout Seen seen) {
	vec4 hall = halls[seen.hall];
	int dress = walls[seen.hall];
	float h = hall.z - seen.at.y;
	seen.uv = seen.at.xy;
	if (dress == 1) {
		vec2 texel = (seen.at.xy - inlay_lies.xy) / inlay_lies.z;
		vec2 size = vec2(textureSize(inlay, 0));
		vec4 let_in = texel.x > 0.0 && texel.y > 0.0 && texel.x < size.x && texel.y < size.y ? textureLod(inlay, texel / size, 0.0) : vec4(0.0);
		seen.n = vec3(0.0, 0.0, -1.0);
		seen.stone = let_in.a > 0.5 ? let_in.rgb : seen.stone;
		return;
	}
	if (dress == 0) {
		vec2 texel = vec2(seen.at.x, -h) / wall_grain;
		vec2 size = vec2(textureSize(wall, 0));
		if (h > snakes.x && h < snakes.y) {
			texel += free * vec2(sin(stirs * 1.1 + texel.y * 0.16 + texel.x * 0.021), 0.8 * sin(stirs * 0.9 + texel.x * 0.11)) * 2.6;
		}
		vec4 cut = textureLod(wall, vec2(texel.x, max(texel.y, 1.0 - size.y)) / size, 0.0);
		bool metal = cut.b > 0.5;
		seen.n = worked(cut.rg);
		seen.own = min((cut.b - (metal ? 128.0 / 255.0 : 0.0)) * 255.0 / 120.0, 1.0);
		seen.stone = metal ? BRONZE : seen.stone;
		return;
	}
	seen.n = vec3(0.0, 0.0, -1.0);
	if (dress == 2) {
		shields_at(seen);
	} else if (niche.y > 0.0) {
		niche_at(from, along, seen);
	}
}
