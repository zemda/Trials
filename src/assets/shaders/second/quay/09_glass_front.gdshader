shader_type canvas_item;
// a glass roof on its way up. The right end of the rectangle is its front, a row of points that all look ahead, broken panes tumble after it

uniform float clock = 0.0;
// from the dark of a pane to its brightest edge
uniform vec4 tones[7] : source_color;
// px behind the front over which it thins out, and what is left of it then
uniform float thick = 120.0;
uniform float rest = 0.34;

varying vec2 along;

void vertex() {
	along = VERTEX;
}

vec4 hash4(vec2 p) {
	vec4 q = fract(vec4(p.xyxy) * vec4(0.1031, 0.1030, 0.0973, 0.1099));
	q += dot(q, q.wzxy + 33.33);
	return fract((q.xxyz + q.yzzw) * q.zywx);
}

// a pane pointing along `way`: x across, y from its foot, then how dark it is there. -1 beside it
float pane(vec2 p, vec2 way, float size, float wide, float lean) {
	vec2 q = vec2(dot(p, vec2(-way.y, way.x)), dot(p, way) + size * 0.42);
	float up = q.y / size;
	if (up < 0.0 || up > 1.0) {
		return -1.0;
	}
	float left = -wide * (up < 0.45 ? mix(0.7, 1.0, up / 0.45) : (1.0 - up) / 0.55);
	float right = wide * (up < 0.62 ? mix(0.9, 0.8, up / 0.62) : (1.0 - up) / 0.38 * 0.8);
	left += lean * wide * 0.25;
	if (q.x < left || q.x > right) {
		return -1.0;
	}
	float edge = min(q.x - left, right - q.x);
	if (up > 0.86 || (edge < 1.0 && q.x < 0.0)) {
		return 6.0;
	}
	if (edge < 1.0) {
		return 4.0;
	}
	return fract(up * 1.7 + q.x / wide * 0.35 + lean) < 0.3 ? 2.0 : 1.0;
}

void fragment() {
	vec2 size = fwidth(along) / fwidth(UV);
	// x: px behind the front
	vec2 at = vec2(floor((1.0 - UV.x) * size.x), floor(UV.y * size.y)) + 0.5;
	float tone = -1.0;
	// the row in front, its longest points at the very front
	float tooth = floor(at.y / 10.0);
	for (float k = -1.0; k <= 1.0 && at.x < 50.0; k += 1.0) {
		vec4 luck = hash4(vec2(tooth + k, 7.0));
		float long = 14.0 + 30.0 * luck.y * luck.y;
		vec2 middle = vec2(5.0 * luck.x + long * 0.58, (tooth + k + 0.5) * 10.0 + (luck.z - 0.5) * 7.0);
		vec2 way = normalize(vec2(-1.0, (luck.w - 0.5) * 0.9));
		tone = max(tone, pane(at - middle, way, long, 3.0 + 5.0 * luck.z, luck.x - 0.5) - (luck.w < 0.4 ? 1.0 : 0.0));
	}
	if (tone < 0.0) {
		const vec2 CELL = vec2(21.0, 18.0);
		// no pane reaches farther than into the next cell
		vec2 cell = floor(at / CELL - 0.5);
		for (float i = 0.0; i <= 1.0; i += 1.0) {
			for (float j = 0.0; j <= 1.0; j += 1.0) {
				vec2 c = cell + vec2(i, j);
				vec4 luck = hash4(c);
				vec2 middle = (c + 0.25 + 0.5 * luck.xy) * CELL;
				if (middle.x < 16.0 || luck.w > mix(1.0, rest, clamp(middle.x / thick, 0.0, 1.0))) {
					continue;
				}
				float turn = luck.z * 6.28 + clock * (luck.x - 0.5) * 7.0;
				float roll = cos(luck.y * 6.28 + clock * (2.0 + 4.0 * luck.x));
				float one = pane(at - middle, vec2(cos(turn), sin(turn)), 9.0 + 13.0 * luck.y, (2.0 + 4.5 * luck.x) * (0.35 + 0.65 * abs(roll)), luck.z - 0.5);
				if (one >= 0.0) {
					// each flashes once in every turn
					tone = max(tone, roll > 0.93 ? 5.0 : max(one - (middle.x > 40.0 ? 1.0 : 0.0), 0.0));
				}
			}
		}
	}
	if (tone < 0.0) {
		vec4 luck = hash4(floor(at / 2.0));
		if (luck.x < 0.985 || luck.y > 1.2 - at.x / thick) {
			discard;
		}
		tone = 3.0;
	}
	COLOR = tones[int(tone)];
}
