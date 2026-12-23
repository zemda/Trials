shader_type canvas_item;
/* a whole worm is one mesh. red says which piece a corner belongs to, green which plate, in an end how far out (px).
   blue is 0 on the far side and for the end in front */

/* WormBody.Piece */
const int PLATE = 0;
const int SEGMENT = 1;
const int SHADE = 2;
const int THIGH = 3;
const int SHIN = 4;
const int TAIL = 5;
const int STUMP = 6;
const float LONG = 16.0;
const float BEND = 16.0;
const float STEEP = 0.78;
/* hip over the road, both bones, half a step, how much of it the foot stands, how high it goes */
const vec2 HIP = vec2(-1.0, -15.0);
const vec2 BONES = vec2(8.5, 15.0);
const float STEP = 10.0;
const float STANDS = 0.62;
const float LIFTS = 6.0;
const float FOLLOWS = 0.13;
/* how fast a beat runs down him and how much of him it takes (px) */
const float RUNS = 520.0;
const float WIDE = 40.0;

/* x, y and how far along the line */
uniform vec3 corners[16];
uniform int count = 2;
uniform float front = 0.0;
/* px, now and when he was whole */
uniform float size = 384.0;
uniform float whole = 384.0;
/* so far behind the front the head covers him */
uniform float neck = 36.0;
/* s since the last beat */
uniform float age = 100.0;
/* tail and closed end behind, the same in front */
uniform vec4 ends = vec4(1.0, 0.0, 0.0, 0.0);
uniform vec2 shake = vec2(0.0);

varying float tone;
varying float blood;

vec2 on_line(float d) {
	int i = 0;
	while (i < count - 2 && d > corners[i + 1].z) {
		i++;
	}
	vec3 from = corners[i];
	vec3 to = corners[i + 1];
	return mix(from.xy, to.xy, (d - from.z) / (to.z - from.z));
}

/* round where the line has corners */
vec2 bent(float d) {
	return (on_line(d - 12.0) + on_line(d - 4.0) + on_line(d + 4.0) + on_line(d + 12.0)) * 0.25;
}

vec2 looks(float d) {
	vec2 way = normalize(on_line(d + BEND) - on_line(d - BEND));
	return abs(way.y) > STEEP ? vec2(way.x < 0.0 ? -1.0 : 1.0, 0.0) : way;
}

float bump(float x) {
	return exp(-x * x);
}

/* a beat runs from his head to his tail, at rest a weak double one every two seconds */
float wave(float behind) {
	float rests = mod(TIME - behind / 240.0, 2.0);
	return bump((behind - age * RUNS + WIDE) / WIDE) + 0.4 * smoothstep(1.4, 2.4, age) * (bump((rests - 0.4) / 0.13) + bump((rests - 0.74) / 0.13));
}

void vertex() {
	int piece = int(COLOR.r * 255.0 + 0.5);
	float number = floor(COLOR.g * 255.0 + 0.5);
	bool near = COLOR.b > 0.5;
	bool ends_here = piece == TAIL || piece == STUMP;
	float at = front - whole + (number + 0.5) * LONG;
	float grows = 1.0;
	float turns = 1.0;
	bool there = at > front - size && at < front - (piece == PLATE ? neck : neck * 0.6);
	if (ends_here) {
		vec2 how = near ? ends.xy : ends.zw;
		grows = piece == TAIL ? how.x : how.y;
		turns = near ? 1.0 : -1.0;
		at = near ? front - size - number * grows : front + number * grows;
		there = grows > 0.01;
	}
	/* both ends of the line lie in rock */
	there = there && at > 0.0 && at < corners[count - 1].z;
	vec2 along = looks(at);
	vec2 place = bent(at);
	float swell = wave(front - at);
	tone = near || ends_here ? 1.0 : 0.42;
	blood = swell;
	place += mod(number, 2.0) < 0.5 ? shake : -shake;

	if (piece == THIGH || piece == SHIN) {
		float side = near ? 0.0 : 1.0;
		float s = fract(front / (2.0 * STEP / STANDS) + number * FOLLOWS + side * 0.5);
		float swings = clamp((s - STANDS) / (1.0 - STANDS), 0.0, 1.0);
		float reach = STEP * (s < STANDS ? 1.0 - 2.0 * s / STANDS : 2.0 * smoothstep(0.0, 1.0, swings) - 1.0);
		vec2 hip = place + along * (HIP.x + side * 6.0) + vec2(0.0, HIP.y + swell * 2.5);
		vec2 foot = on_line(at + HIP.x + side * 6.0 + reach) - vec2(0.0, sin(swings * PI) * LIFTS + side * 1.5);
		vec2 leg = foot - hip;
		float c = min(length(leg), BONES.x + BONES.y - 0.1);
		float x = (c * c + BONES.x * BONES.x - BONES.y * BONES.y) / (2.0 * c);
		float way = along.x < 0.0 ? -1.0 : 1.0;
		vec2 down = leg / length(leg);
		vec2 knee = hip + down * x + vec2(down.y, -down.x) * way * sqrt(max(BONES.x * BONES.x - x * x, 0.0));
		vec2 bone = normalize(piece == THIGH ? knee - hip : foot - knee);
		VERTEX = (piece == THIGH ? hip : knee) + bone * VERTEX.x + vec2(-bone.y, bone.x) * way * VERTEX.y;
	} else {
		vec2 v = VERTEX * vec2(turns, 1.0);
		float low = smoothstep(-40.0, -14.0, v.y);
		if (piece == PLATE) {
			v += vec2(-2.5, 3.5) * swell * low;
		} else if (piece == SEGMENT) {
			v += vec2(v.x * 0.14, 4.0) * swell * low;
		} else if (piece == TAIL) {
			v *= grows;
			float loose = max(front - size - at, 0.0) / 90.0;
			v.y -= (swell * 7.0 + v.x * 0.05 * sin(TIME * 2.6 - loose * 3.0)) * loose * loose;
		} else if (piece == STUMP) {
			v.x *= v.x * turns < 0.0 ? grows * (1.0 + 0.1 * swell) : 1.0;
		}
		vec2 over = along * v.x;
		if (ends_here) {
			/* they are long, both sides lie on the line */
			vec2 lain = bent(at + v.x) - bent(at);
			over = abs(lain.x) > 0.5 * abs(v.x) ? lain : over;
		}
		VERTEX = place + over + vec2(0.0, v.y);
	}
	if (!there) {
		VERTEX = vec2(0.0);
	}
	COLOR = vec4(1.0, 1.0, 1.0, COLOR.a);
}

void fragment() {
	/* red flesh fills, horn only shines a little */
	float flesh = clamp((COLOR.r - COLOR.b) * 6.0, 0.0, 1.0);
	COLOR.rgb *= tone * (1.0 + blood * mix(0.14, 0.55, flesh));
}
