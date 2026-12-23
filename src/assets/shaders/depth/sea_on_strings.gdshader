shader_type canvas_item;
render_mode unshaded, blend_disabled;

// the drawing holds names of tones, see Sheet
uniform vec4 tones[64] : source_color;
uniform bool named = false;
// s the world has gone on
uniform float clock = 0.0;
// rows of the drawing where nothing moves any more and where all of it does
uniform vec2 rows = vec2(300.0, 160.0);
// texels it is lifted at the left and at the right end
uniform vec2 lifts = vec2(1.0, 9.0);
// texel a lamp turns at, how far behind it the water stands
uniform vec2 lamp = vec2(-1e4);
uniform float behind = 120.0;
uniform float turns = 0.8;
uniform float turned = -0.9;
uniform vec3 amber : source_color = vec3(1.0, 0.62, 0.27);

float hash(float n) {
	return fract(sin(n * 127.1 + 311.7) * 43758.5453);
}

vec3 lamplight(vec3 own, vec2 at) {
	float angle = clock * turns + turned;
	float away = cos(angle);
	vec2 off = at - lamp;
	if (away <= 0.0 || abs(off.x) > 700.0) {
		return own;
	}
	vec2 spot = vec2(behind * sin(angle) / max(away, 0.12), -14.0);
	float wide = 20.0 + 26.0 / max(away, 0.25);
	float strong = smoothstep(0.0, 0.5, away);
	vec2 d = (off - spot) / vec2(wide, 40.0);
	float lit = exp(-dot(d, d));
	float t = off.x / (abs(spot.x) < 1.0 ? 1.0 : spot.x);
	float half_wide = mix(2.0, 34.0, t);
	float ray = step(0.0, t) * step(t, 1.2) * smoothstep(half_wide, half_wide * 0.3, abs(off.y - spot.y * t)) * (1.0 - 0.7 * t);
	float bright = dot(own, vec3(0.3, 0.55, 0.15));
	return mix(own, vec3(bright), 0.7 * lit * strong) + amber * (bright * 3.0 * lit + 0.03 * lit + 0.075 * ray) * strong;
}

void fragment() {
	vec2 at = floor(UV / TEXTURE_PIXEL_SIZE);
	float along = UV.x;
	float moves = smoothstep(rows.x, rows.y, at.y);
	float lift = mix(lifts.x, lifts.y, along * along);
	float pull = 0.62 * sin(at.x * 0.019 - clock * 1.9) + 0.38 * sin(at.x * 0.0083 - clock * 1.15 + 1.3);
	float run = 1.4 * sin(at.x * 0.11 + at.y * 0.07 + clock * 3.6) * smoothstep(0.0, 0.5, moves) * step(at.y, rows.x) * along;
	ivec2 texel = ivec2(int(at.x), int(clamp(floor(at.y + lift * pull * moves + run + 0.5), 0.0, 1.0 / TEXTURE_PIXEL_SIZE.y - 1.0)));
	vec4 own = texelFetch(TEXTURE, texel, 0);
	if (named) {
		own = tones[int(own.r * 255.0 + 0.5)];
	}
	if (own.a < 0.5) {
		discard;
	}
	// foam runs down where the water comes over
	float column = floor(at.x * 0.5);
	float falls = fract(hash(column) * 7.0 + at.y * (0.004 + 0.004 * hash(column + 9.0)) - clock * (0.55 + 0.5 * hash(column + 3.0)));
	float pale = smoothstep(0.12, 0.40, own.g);
	vec3 color = own.rgb * mix(1.0, 0.70 + 0.62 * falls * falls, pale * moves);
	COLOR = vec4(lamplight(color, at), 1.0);
}
