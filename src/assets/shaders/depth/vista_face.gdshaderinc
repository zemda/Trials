// a sheet has a thickness, where it is open one looks past it or at its side
// comes after bool stands(vec2 q), false where a texel of the sheet is open, and vec4 art(vec2 q), its colour, alpha below 0.9 shines by itself
uniform float far_scale = 0.74;
uniform int max_steps = 32;
uniform vec3 side_tone : source_color;

varying vec2 texel;

void vertex() {
	texel = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// the way out of the sheet near its edge, over a few texels so that the steps of a round edge do not count
vec2 open_side(vec2 q, vec2 reach) {
	vec2 way = -normalize(reach);
	for (float turn = 0.0; turn < TAU; turn += TAU / 12.0) {
		vec2 around = vec2(cos(turn), sin(turn));
		way += stands(q + around * 4.0) ? -around : around;
	}
	return way;
}

vec4 face_at(vec2 q) {
	vec4 face = art(q);
	float depth = depth_of(near_scale);
	bool side = face.a < 0.5;
	bool turned_away = false;
	if (side) {
		vec2 reach = (q - view_center * near_scale) * (near_scale / far_scale - 1.0);
		float count = min(ceil(max(abs(reach.x), abs(reach.y))), float(max_steps));
		float i = 1.0;
		while (i <= count && !stands(q + reach * i / count)) {
			i++;
		}
		if (i > count) {
			return vec4(0.0);
		}
		turned_away = dot(open_side(q + reach * i / count, reach), light_slope) >= 0.0;
		face = vec4(side_tone * (turned_away ? 0.55 : 1.0), 1.0);
		depth = depth_of(mix(near_scale, far_scale, i / count));
	}
	return vec4(face.a < 0.9 ? face.rgb * daylight : placed(face.rgb, q, depth, turned_away), side ? SIDE : 1.0);
}
