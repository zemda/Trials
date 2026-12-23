shader_type canvas_item;
render_mode unshaded;
// Her whole house as one room for the eye: all its halls behind the play plane, mirrored in their polished floors.

#include "res://assets/shaders/stone/house/house_parts.gdshaderinc"
#include "res://assets/shaders/stone/house/house_outside.gdshaderinc"

varying vec2 world;

// px beside the middle of the view that the eye reaches in a hall
const float ASIDE = 1200.0;

// what the eye meets from start on
Seen look_into(vec2 from, vec2 along, float start, float free) {
	Seen seen = Seen(NOTHING, vec3(0.0), vec3(0.0, 0.0, -1.0), BACK, 0, 1.0, vec3(-1.0), vec2(0.0));
	int i = hall_of(from.x + along.x * start);
	int last = hall_count - 1;
	if (i == last) {
		if (!outside_at(from, along, start, seen)) {
			return seen;
		}
		start = seen.way;
		seen.stone = vec3(-1.0);
		i = last - 1;
	}
	int turn = along.x > 0.0 ? 1 : -1;
	float level_from = along.y > 0.0 ? 1.0 : 0.0;
	for (int hop = 0; hop < 6; hop++) {
		vec4 hall = halls[i];
		float to_side = abs(along.x) > 0.001 ? ((turn > 0 ? halls[i + 1].x : hall.x) - from.x) / along.x : NOTHING;
		float to_level = abs(along.y) > 0.001 ? (mix(hall.y, hall.z, level_from) - from.y) / along.y : NOTHING;
		float to_back = 1.0 + hall.w / eye;
		seen.way = min(to_side, min(to_level, to_back));
		seen.at = place(from, along, seen.way);
		seen.hall = i;
		if (seen.way < to_side) {
			seen.what = seen.way == to_back ? BACK : along.y > 0.0 ? FLOOR : ROOF;
			break;
		}
		int next = i + turn;
		if (next == last && seen.at.y > gate.x && seen.at.z < gate.y) {
			outside_at(from, along, seen.way, seen);
			break;
		}
		if (next < 0 || next == last || seen.at.y < halls[next].y || seen.at.y > halls[next].z || seen.at.z > halls[next].w) {
			side_at(float(-turn), next == last, seen);
			break;
		}
		i = next;
	}
	if (seen.what == BACK) {
		back_at(from, along, free, seen);
	} else if (seen.what == ROOF) {
		roof_at(from, along, seen);
	}
	for (int row = 0; row < 4; row++) {
		float z = rows.x + rows.y * float(row);
		float x = from.x + along.x * (1.0 + z / eye);
		int hall = hall_of(x);
		vec4 set = columns[hall];
		float stands = set.x + set.y * round((x - set.x) / set.y);
		if (row == 0 && broken.z > 0.0 && abs(stands - broken.x) < 1.0) {
			continue;
		}
		if ((int(set.w) >> row & 1) == 1 && stands > halls[hall].x && stands < halls[hall + 1].x && column_at(from, along, vec2(stands, z), set.z, halls[hall].z, halls[hall].y, start, seen)) {
			seen.hall = hall;
			break;
		}
	}
	float beside = from.x + along.x * (1.0 + broken.y / eye) - broken.x;
	if (broken.z > 0.0 && beside > -90.0 && beside < 330.0) {
		int around = hall_of(broken.x);
		ruin_at(from, along, columns[around].z, halls[around].z, halls[around].y, start, seen);
	}
	for (int k = 0; k < 2; k++) {
		ledge_at(from, along, ledges[k], feet[k], start, seen);
	}
	if (flooded >= span.x && flooded <= span.y) {
		for (float row = 0.0; row < crowded.y; row += 1.0) {
			crowd_at(from, along, row, start, free, seen);
		}
	}
	if (coil.z > 0.0) {
		coil_at(from, along, start, seen);
	}
	if (hunt_lies.z > 0.0) {
		hunt_at(from, along, start, seen);
	}
	return seen;
}

float her_light(vec3 at) {
	return gold * smoothstep(her.z - 20.0, her.z + 20.0, at.x) * smoothstep(her.w + 20.0, her.w - 20.0, at.x);
}

// polished: hardly a colour of its own, bright where it throws a light into the eye
vec3 polish(Seen seen, vec2 from, vec3 stone, float shine, float lit) {
	vec3 to_eye = normalize(vec3(from, -eye) - seen.at);
	float gloss = seen.what == FIGURE ? 0.12 : 1.0;
	float edge = 1.0 - clamp(dot(seen.n, to_eye), 0.0, 1.0);
	edge *= gloss * edge * edge;
	bool blunt = seen.what == STEPS || seen.what == SIDE;
	bool up = seen.n.y < -0.9;
	vec3 color = starry * (stone * (0.8 + 2.2 * max(dot(seen.n, vec3(-0.45, -0.75, -0.48)), 0.0)) + edge * mix(0.36, 0.2, lit) * (blunt ? 0.3 : 1.0));
	vec3 way = vec3(eyes, -110.0) - seen.at;
	float far = length(way);
	way /= far;
	float glint = pow(max(dot(seen.n, normalize(way + to_eye)), 0.0), shine);
	color += his * lit / (1.0 + far * far / 400000.0) * (stone * 2.4 * max(dot(seen.n, way), 0.0) + glint * (up ? 0.0 : 0.55 * gloss));
	float hot = her_light(seen.at);
	if (hot > 0.0) {
		way = normalize(vec3(her.xy, 40.0) - seen.at);
		glint = pow(max(dot(seen.n, normalize(way + to_eye)), 0.0), shine);
		color += hers * hot * (stone * (seen.what == BACK ? 1.2 : 2.2) * max(dot(seen.n, way), 0.0) + glint * 0.85 * gloss + edge * 0.2 * max(seen.n.x, 0.0));
	}
	if (dawn > 0.0) {
		float falls = day(seen.at, up);
		glint = up ? 0.0 : pow(max(dot(seen.n, normalize(SUNRISE + to_eye)), 0.0), shine * 0.3);
		vec3 sun = stone * 2.6 * max(dot(seen.n, SUNRISE), 0.0) + glint * 0.9 + edge * (blunt ? 0.16 : 1.2) * max(seen.n.x, 0.0);
		sun += up ? 0.035 + stone * 1.3 : vec3(0.0);
		color += morning * dawn * (falls * sun + 0.5 * stone * max(seen.n.x, 0.12) * (step(her.z, seen.at.x) * 0.25 + falls));
	}
	return color * seen.own;
}

vec3 stone_of(Seen seen, float spread) {
	return seen.stone.r >= 0.0 ? seen.stone : textureLod(marble, seen.uv / 512.0, log2(max(spread, 1.0))).rgb;
}

vec3 color_of(Seen seen, vec2 from, vec2 along, float lit) {
	if (seen.what == OUTSIDE) {
		return beyond(from, along);
	}
	vec3 stone = stone_of(seen, seen.way);
	if (seen.stone.r < 0.0) {
		stone = seen.what == ROUND ? mix(stone, min(stone, vec3(0.13)), 0.4) : seen.what == STEPS || seen.what == SIDE ? min(stone, 0.075 + 0.12 * stone) : seen.what == BACK ? min(stone, 0.05 + 0.2 * stone) : stone;
	}
	vec3 color = night + polish(seen, from, stone, seen.what == ROUND ? 70.0 : 26.0, lit);
	float air = clamp((seen.way - 1.0) * eye / 1100.0, 0.0, 1.0);
	vec3 veil = haze + hers * her_light(seen.at) * 0.10 + morning * dawn * day(seen.at, false) * 0.16;
	color = mix(color, veil, 0.62 * air * air + 0.12 * air);
	if (seen.what == STEPS && seen.n.y > -0.5) {
		color *= mix(1.0, 0.5, dawn);
	} else if (seen.what == STEPS) {
		color = color * 0.7 + sky_at(vec2(along.x, -abs(along.y) - 4.0)) * dawn * 0.30 * seen.own;
	}
	return color;
}

// the floor: what it is, and what stands on its head in it
vec3 floor_of(vec2 from, vec2 along, float level, float down, bool wet, float lit, float free) {
	Seen ground;
	ground.at = place(from, along, down);
	ground.n = vec3(0.0, -1.0, 0.0);
	ground.own = 1.0;
	ground.what = FLOOR;
	vec2 up = vec2(along.x, -along.y);
	vec3 stone = vec3(0.012, 0.016, 0.022);
	if (wet) {
		up.x += sin(ground.at.z * 0.11 + TIME * 0.8 + 2.0 * sin(ground.at.x * 0.013 + TIME * 0.3)) * 0.8;
	} else {
		stone = textureLod(marble, ground.at.xz / 512.0, log2(max(down * 1.6, 1.0))).rgb;
		up.x += (stone.b - 0.12) * 8.0;
	}
	from.y = 2.0 * level - from.y;
	vec3 image = color_of(look_into(from, up, max(down, 1.0), free), from, up, lit);
	float mirror = 1.0 - along.y / length(vec3(along, eye));
	mirror *= mirror * mirror;
	mirror = 0.40 + 0.52 * mirror * mirror;
	if (wet) {
		return stone + image * (0.10 + 0.82 * mirror);
	}
	// where its slabs meet
	vec2 joint = abs(fract(ground.at.xz / coffers.x) - 0.5) * coffers.x;
	vec2 wide = max(vec2(down, down * down * eye / max(from.y - level, 1.0)), vec2(1.0));
	mirror *= 1.0 - 0.45 * max(clamp(1.0 - joint.x / wide.x, 0.0, 1.0), clamp(1.0 - joint.y / wide.y, 0.0, 1.0) * 0.6);
	// her light lies in the aisles between the rows
	float aisle = abs(fract((ground.at.z - rows.x) / rows.y + 0.5) - 0.5) * rows.y;
	vec3 color = night + polish(ground, vec2(from.x, 2.0 * level - from.y), stone * 0.55, 60.0, lit);
	color += hers * her_light(ground.at) * (0.02 + 0.10 * smoothstep(14.0, 46.0, aisle)) * (0.4 + 3.0 * stone.g);
	return color * (1.0 - 0.6 * mirror) + image * mirror;
}

vec3 house(vec2 pixel) {
	vec2 along = pixel - view_center;
	float lit = seen_by_him(pixel);
	float free = 1.0 - lit;
	int here = hall_of(pixel.x);
	bool out_there = here == hall_count - 1;
	// behind the rock
	if (pixel.y < halls[here].y || out_there && pixel.x < stair.y && pixel.y > halls[here - 1].z + stair.w * (floor((pixel.x - stair.x) / stair.z) + 1.0) + 1.0) {
		return night;
	}
	// the ground he stands on is the same floor, it comes on towards the eye
	float level = out_there ? quay() : halls[here].z;
	if (pixel.y > level && along.y > 1.0) {
		return floor_of(view_center, along, level, (level - view_center.y) / along.y, here == flooded, lit, free);
	}
	Seen seen = look_into(view_center, along, 1.0, free);
	if (seen.what == FLOOR) {
		return floor_of(view_center, along, halls[seen.hall].z, seen.way, seen.hall == flooded, lit, free);
	}
	if (along.y > 1.0 && seen.what == OUTSIDE || seen.what == STEPS) {
		float down = (quay() - view_center.y) / along.y;
		if (along.y > 1.0 && down < seen.way && down > 1.0 && view_center.x + along.x * down > stair.y && (down - 1.0) * eye < broad) {
			return floor_of(view_center, along, quay(), down, false, lit, free);
		}
	}
	return color_of(seen, view_center, along, lit);
}

// the morning hangs in the air of the hall
vec3 beams(vec2 pixel) {
	vec2 along = pixel - view_center;
	float sum = 0.0;
	float start = hash(pixel);
	vec4 hall = halls[hall_count - 2];
	for (float i = 0.0; i < 10.0; i += 1.0) {
		vec3 there = place(view_center, along, 1.0 + hall.w / eye * (i + start) / 10.0);
		sum += there.y < hall.z && there.x < stair.x ? day(there, true) : 0.0;
	}
	return morning * dawn * sum * 0.036;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	ivec2 all_ = ivec2(0, hall_count - 1);
	span = ivec2(hall_among(all_, view_center.x - ASIDE), hall_among(all_, view_center.x + ASIDE));
	for (int k = 0; k < 2; k++) {
		feet[k] = halls[hall_among(all_, ledges[k].x)].z;
	}
}

void fragment() {
	vec2 pixel = floor(world) + 0.5;
	vec3 color = house(pixel);
	if (dawn > 0.0 && abs(view_center.x - stair.x + 480.0) < 900.0) {
		color += beams(pixel);
	}
	// under the first door there is a line of her light
	vec2 off = vec2(halls[1].x - pixel.x, abs(pixel.y - halls[0].z));
	if (gold > 0.0 && off.x > 0.0 && off.x < 140.0) {
		color += hers * gold * (0.9 * exp(-off.x / 20.0 - off.y / 1.6) + 0.18 * exp(-off.x / 44.0 - off.y / 10.0));
	}
	COLOR = vec4(color + (hash(pixel) - 0.5) / 90.0, 1.0);
}
