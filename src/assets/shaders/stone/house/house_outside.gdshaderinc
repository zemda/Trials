// What lies before her gate: the front of the house, the stair, the sea and whoever sits in it. After house_parts.gdshaderinc

group_uniforms Gate;
// y of its lintel, px it is open into the depth
uniform vec2 gate = vec2(-988.0, 960.0);
// x of the columns before the front, px thick, y of their top, px into the depth the front runs on
uniform vec4 front = vec4(6236.0, 44.0, -1070.0, 2600.0);
// where it begins and ends, px a step is wide and high
uniform vec4 stair = vec4(6144.0, 7536.0, 48.0, 16.0);
// px into the depth
uniform float broad = 1040.0;
uniform float sea = 200.0;
uniform sampler2D sky : filter_linear, repeat_disable;
// px of the picture that lies where the eye looks straight ahead
uniform vec2 sky_middle = vec2(512.0, 300.0);
// how he is worked, as the walls are. His foot is the middle of its lower edge
uniform sampler2D giant : filter_linear, repeat_disable, hint_default_transparent;
uniform sampler2D giant_arm : filter_linear, repeat_disable, hint_default_transparent;
// x, y, how often its size he is away, px a texel covers
uniform vec4 giant_sits = vec4(9170.0, 480.0, 11.0, 11.0);
// where it turns: in him, in the arm
uniform vec4 elbow = vec4(38.5, 135.0, 50.0, 90.0);
// turns of the arm
uniform float lowered = 0.0;
// on him and around him: x, y in his picture, how high its wings are, and 1 if it flies, 0.5 if it sits
uniform vec4 birds[6];
group_uniforms;

const vec3 SUNRISE = vec3(0.553, -0.12, 0.825);
const vec3 DEEP_SEA = vec3(0.030, 0.042, 0.066);
// of the morning that lies on it all night
const float UNLIT = 0.05;

float quay() {
	return halls[hall_count - 2].z + stair.w * (stair.y - stair.x) / stair.z;
}

// from and to in depth, height
uniform vec3 shut = vec3(40.0, 260.0, 190.0);

// the doors he shut behind him, two leaves of bronze with a bar across
void doors_at(inout Seen seen) {
	vec2 at = vec2(seen.at.z - shut.x, -seen.at.y);
	float wide = shut.y - shut.x;
	float rim = min(min(at.x, wide - at.x), shut.z - at.y);
	if (rim < -22.0) {
		return;
	}
	if (rim < 0.0) {
		seen.own = rim > -3.0 ? 0.3 : abs(rim + 13.0) < 1.5 ? 0.5 : 1.3;
		return;
	}
	vec2 cell = vec2(0.5 * wide, shut.z / 4.0);
	vec2 in_ = mod(at, cell);
	vec2 near = min(in_, cell - in_);
	float border = min(near.x, near.y);
	float falls = border > 9.0 && border < 13.0 ? 0.8 : 0.0;
	seen.n = normalize(near.x < near.y ? vec3(1.0, 0.0, falls * sign(0.5 * cell.x - in_.x)) : vec3(1.0, falls * sign(in_.y - 0.5 * cell.y), 0.0));
	float old = 0.6 + 2.6 * textureLod(marble, seen.at.zy / 300.0, 0.0).g;
	seen.stone = BRONZE * old * (0.6 + 0.25 * step(13.0, border));
	seen.own = border < 1.0 ? 0.25 : 1.0;
	vec2 nail = near.x < near.y ? vec2(near.x - 5.0, mod(at.y, 15.8) - 7.9) : vec2(mod(at.x, 15.7) - 7.85, near.y - 5.0);
	if (dot(nail, nail) < 11.0) {
		seen.n = normalize(vec3(3.3, -nail.y, nail.x));
		seen.stone = BRONZE * 1.3;
	}
	float off = at.y - 88.0;
	if (abs(off) < 8.0) {
		seen.n = normalize(vec3(1.0, abs(off) > 5.5 ? -0.9 * sign(off) : 0.0, 0.0));
		seen.stone = vec3(0.13, 0.105, 0.085) * old * (0.8 + 0.4 * hash(vec2(floor(at.y / 2.0), 5.0)));
		seen.own = 1.0;
	} else if (off < 0.0 && off > -17.0) {
		seen.own *= 0.4;
	}
}

void side_at(float faces, bool gated, inout Seen seen) {
	seen.what = SIDE;
	seen.n = vec3(faces, 0.0, 0.0);
	seen.own = 1.0;
	seen.stone = vec3(-1.0);
	seen.uv = seen.at.zy;
	// blocks laid in courses, and the frame round the gate
	float row = floor(seen.at.y / 72.0);
	vec2 block = vec2(fract(seen.at.z / 168.0 + 0.5 * mod(row, 2.0)) * 168.0, fract(seen.at.y / 72.0) * 72.0);
	seen.own *= min(block.x, block.y) < 4.0 ? 0.45 : 1.0;
	if (!gated) {
		if (seen.hall == 0 && faces > 0.0) {
			doors_at(seen);
		}
		return;
	}
	vec2 off = vec2(seen.at.z - gate.y, gate.x - seen.at.y);
	float frame = max(off.x, off.y);
	if (frame < 58.0) {
		seen.own = frame < 6.0 ? 1.25 : abs(frame - 30.0) < 5.0 ? 0.4 : 0.95;
		seen.n = normalize(vec3(faces, off.y > off.x ? 0.5 * sign(30.0 - frame) : 0.0, off.x > off.y ? 0.5 * sign(frame - 30.0) : 0.0));
	}
}

void steps_at(vec2 from, vec2 along, float start, inout Seen seen) {
	float slope = stair.w / stair.z;
	float top = halls[hall_count - 2].z;
	float falls = along.y - along.x * slope;
	if (falls <= 0.0) {
		return;
	}
	// to the line over all edges, then down to the tread or against the riser
	float way = max((top + (from.x - stair.x) * slope - from.y) / falls, start);
	float x = from.x + along.x * way;
	if (x > stair.y || x < stair.x) {
		return;
	}
	float nr = floor((x - stair.x) / stair.z);
	float tread = top + stair.w * (nr + 1.0);
	float to_tread = along.y > 0.0 ? (tread - from.y) / along.y : NOTHING;
	float to_riser = along.x < 0.0 ? (stair.x + stair.z * nr - from.x) / along.x : NOTHING;
	float to_next = along.x > 0.0 ? (stair.x + stair.z * (nr + 1.0) - from.x) / along.x : NOTHING;
	if (to_next < to_tread) {
		to_tread = along.y > 0.0 ? (tread + stair.w - from.y) / along.y : NOTHING;
	}
	way = min(to_tread, to_riser);
	vec3 there = place(from, along, way);
	if (way < start || way > seen.way || there.z > broad) {
		return;
	}
	bool riser = to_riser < to_tread;
	seen.way = way;
	seen.at = there;
	seen.what = STEPS;
	seen.n = riser ? vec3(1.0, 0.0, 0.0) : vec3(0.0, -1.0, 0.0);
	seen.own = riser ? 0.9 : 0.75 + 0.25 * smoothstep(0.0, 14.0, fract((there.x - stair.x) / stair.z) * stair.z);
	seen.uv = riser ? there.zy : there.xz;
	seen.stone = vec3(-1.0);
}

// true if it goes back in through the gate
bool outside_at(vec2 from, vec2 along, float start, inout Seen seen) {
	bool back_in = false;
	seen.way = FAR_OUT;
	seen.what = OUTSIDE;
	seen.own = 1.0;
	seen.hall = hall_count - 1;
	if (along.x < 0.0) {
		float way = (stair.x - from.x) / along.x;
		vec3 there = place(from, along, way);
		if (way > start && there.z < front.w && there.y > front.z - 150.0) {
			seen.way = way;
			seen.at = there;
			side_at(1.0, true, seen);
			back_in = there.y > gate.x && there.z < gate.y;
		}
		// the beam that lies on the columns
		way = (front.x + front.y * 1.3 - from.x) / along.x;
		there = place(from, along, way);
		if (way > start && way < seen.way && there.y < front.z && there.y > front.z - 150.0 && there.z < front.w) {
			float h = front.z - there.y;
			seen.way = way;
			seen.at = there;
			seen.what = SIDE;
			seen.uv = there.zy;
			seen.stone = vec3(-1.0);
			seen.n = vec3(1.0, 0.0, 0.0);
			seen.own = h < 8.0 ? 1.2 : h < 12.0 ? 0.35 : h > 56.0 && h < 62.0 ? 0.35 : h > 62.0 && h < 118.0 && fract(there.z / 92.0) < 0.36 ? 0.55 : h > 118.0 ? 1.15 : 0.9;
			back_in = false;
		}
	}
	float before = seen.way;
	steps_at(from, along, start, seen);
	for (float nr = 0.0; nr < 7.0; nr += 1.0) {
		if (column_at(from, along, vec2(front.x, gate.y + 90.0 + nr * 250.0), front.y, halls[hall_count - 2].z, front.z, start, seen)) {
			break;
		}
	}
	return back_in && seen.way == before;
}

vec4 him_at(vec2 there) {
	vec2 size = vec2(textureSize(giant, 0));
	vec2 texel = (there - giant_sits.xy) / giant_sits.w + vec2(size.x * 0.5, size.y);
	vec4 body = texel.x > 0.0 && texel.x < size.x && texel.y > 0.0 && texel.y < size.y ? textureLod(giant, texel / size, 0.0) : vec4(0.0);
	vec2 arm_size = vec2(textureSize(giant_arm, 0));
	vec2 off = texel - elbow.xy;
	float c = cos(lowered * TAU);
	float s = sin(lowered * TAU);
	vec2 turned = vec2(off.x * c + off.y * s, off.y * c - off.x * s) + elbow.zw;
	vec4 arm = turned.x > 0.0 && turned.x < arm_size.x && turned.y > 0.0 && turned.y < arm_size.y ? textureLod(giant_arm, turned / arm_size, 0.0) : vec4(0.0);
	return arm.a > 0.5 ? arm : body;
}

vec3 sky_at(vec2 along) {
	return textureLod(sky, (along + sky_middle) / vec2(textureSize(sky, 0)), 0.0).rgb;
}

bool bird_at(vec2 there) {
	vec2 size = vec2(textureSize(giant, 0));
	vec2 texel = (there - giant_sits.xy) / giant_sits.w + vec2(size.x * 0.5, size.y);
	if (texel.y > size.y * 0.5) {
		return false;
	}
	for (int i = 0; i < 6; i++) {
		vec2 off = texel - birds[i].xy;
		vec2 away = abs(off);
		if (away.x > 7.0 || away.y > 7.0 || birds[i].w == 0.0) {
			continue;
		}
		if (birds[i].w < 0.8) {
			if (length((off + vec2(0.0, 1.6)) * vec2(1.0, 0.7)) < 1.7 || length(off + vec2(1.0, 4.2)) < 1.1) {
				return true;
			}
		} else if (length(off * vec2(0.42, 0.9)) < 1.1 || away.x < 6.6 && abs(off.y + birds[i].z * min(away.x, 8.0 - away.x) * 0.95) < 1.0 - 0.07 * away.x) {
			return true;
		}
	}
	return false;
}

vec3 sky_with_him(vec2 from, vec2 along) {
	if (bird_at(from + along * giant_sits.z)) {
		return vec3(0.020, 0.024, 0.040);
	}
	vec4 stone = him_at(from + along * giant_sits.z);
	if (stone.a < 0.5) {
		return sky_at(along);
	}
	vec2 n = stone.rg * 255.0 / 127.0 - 1.0;
	float rim = smoothstep(0.62, 1.0, n.x * 0.93 - n.y * 0.36);
	float soft = max(n.x * 0.8 - n.y * 0.6, 0.0);
	float low = smoothstep(-90.0, 10.0, -abs(along.y));
	return mix(vec3(0.024, 0.030, 0.052) * (0.5 + 1.2 * stone.b), sky_at(vec2(along.x, -6.0)), 0.10 + 0.22 * low) + morning * (rim * 0.62 + soft * soft * 0.14);
}

vec3 beyond(vec2 from, vec2 along) {
	if (along.y <= 0.0) {
		return sky_with_him(from, along) * max(dawn, UNLIT);
	}
	float way = (sea - from.y) / along.y;
	if (way > giant_sits.z && him_at(from + along * giant_sits.z).a > 0.5) {
		return sky_with_him(from, along) * max(dawn, UNLIT);
	}
	vec3 there = place(from, along, way);
	// a long low swell, finer towards the eye
	float swell = sin(there.z * 0.011 + 1.3 * sin(there.x * 0.0021 + TIME * 0.11) - TIME * 0.5) + 0.6 * sin(there.z * 0.027 - there.x * 0.006 + TIME * 0.7);
	float near = clamp(along.y / 60.0, 0.0, 1.0);
	vec2 up = vec2(along.x + swell * 1.2, -along.y - (0.8 + swell * 0.8) * (0.4 + 3.0 * near));
	return mix(sky_with_him(vec2(from.x, 2.0 * sea - from.y), up), DEEP_SEA, 0.16 + 0.62 * near) * max(dawn, UNLIT);
}

// how much of the morning gets there
float day(vec3 at, bool past_columns) {
	float inside = stair.x - at.x;
	if (inside <= 0.0) {
		return 1.0;
	}
	int hall = hall_count - 2;
	if (at.x < halls[hall].x) {
		return 0.0;
	}
	float t = inside / SUNRISE.x;
	float falls = smoothstep(90.0, -90.0, at.z + t * SUNRISE.z - gate.y) * smoothstep(-80.0, 80.0, at.y + t * SUNRISE.y - gate.x);
	if (past_columns && falls > 0.0) {
		vec4 set = columns[hall];
		int stands = int(set.w);
		for (int row = 0; row < 4; row++) {
			float to_row = (rows.x + rows.y * float(row) - at.z) / SUNRISE.z;
			float x = at.x + to_row * SUNRISE.x;
			float off = abs(x - set.x - set.y * round((x - set.x) / set.y)) * SUNRISE.z;
			falls *= (stands >> row & 1) == 0 || to_row < 0.0 || x > stair.x ? 1.0 : smoothstep(set.z * 0.75, set.z * 1.25, off);
		}
	}
	return falls / (1.0 + inside / 700.0);
}
