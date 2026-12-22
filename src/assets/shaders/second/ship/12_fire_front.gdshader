shader_type canvas_item;
// the front of a fire caught in the middle: tongues as thin as glass like in the explosion behind the ship, row after row comes out of its depth, the newest lie on top.
// It is the right end of the rectangle, whichever way that is turned

uniform float clock = 0.0;
// eight petals side by side, red says how hot
uniform sampler2D petals : hint_default_transparent, filter_linear, repeat_disable;
// from soot to the thin rim of a tongue
uniform vec4 ramp[9] : source_color;
// where it begins to kill
uniform vec4 edge : source_color = vec4(0.886, 0.933, 0.886, 1.0);
// px between two rows of tongues, and how wide a tongue is
uniform float apart = 34.0;
uniform float wide = 64.0;
// px over which it cools down
uniform float hot = 230.0;
// the fire ends along the upper side of the rectangle as well, with a round corner
uniform bool ends = false;
uniform float corner = 90.0;

const int ROWS = 8;
const float KINDS = 8.0;
// px the last row sinks back behind the next one
const float LAG = 26.0;
// no gap between two tongues is deeper
const float DEEPEST = 58.0;

varying vec2 along;

void vertex() {
	along = VERTEX;
}

float bayer(vec2 at) {
	ivec2 c = ivec2(mod(at, 4.0));
	const float order[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};
	return (order[c.y * 4 + c.x] + 0.5) / 16.0;
}

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

// px behind the front at which a row begins here, `place` counts the rows from the front. `tongue` is which one it is and how far to its side
float rim(float line, float inside, float place, float row, out vec2 tongue) {
	float width = wide * (0.55 + 0.9 * hash(vec2(row, 3.0)));
	// they lick to and fro on their way
	float bent = line + 13.0 * sin(line * 0.017 + row * 2.1) + (4.0 + 7.0 * hash(vec2(row, 5.0))) * sin(inside * 0.055 + row * 1.7 + clock * 1.1);
	float cells = bent / width + hash(vec2(row, 7.0));
	float which = floor(cells);
	float own = hash(vec2(which, row));
	float lean = (hash(vec2(which + 31.0, row)) - 0.5) * 1.1;
	float side = (cells - which - 0.5 - lean * 0.5) * 2.0;
	side = clamp(side / (side < 0.0 ? 1.0 + lean : 1.0 - lean), -1.0, 1.0);
	tongue = vec2(own, side);
	float flank = pow(abs(side), 0.5 + 0.35 * own) * (16.0 + 42.0 * own * own);
	float back = place < 0.0 ? -place * LAG : place * apart * (1.0 + 0.1 * place);
	return back + flank + clamp(place, 0.0, 1.6) * 30.0 * hash(vec2(which + 53.0, row)) + 12.0 * hash(vec2(which + 17.0, row)) * (1.0 - own);
}

void fragment() {
	vec2 size = fwidth(along) / fwidth(UV);
	vec2 at = floor(UV * size) + 0.5;
	float inside = size.x - at.x;
	float line = at.y;
	float cooled = inside;
	float dark = 0.0;
	bool is_corner = inside < corner;
	// away from the corner the row below it is dark and lies over it
	if (ends && at.y < corner - (is_corner ? 0.0 : 24.0 * abs(sin((inside - corner) * 0.06)))) {
		vec2 left = vec2(corner - inside, corner - at.y);
		dark = smoothstep(corner, corner * 3.2, inside) * smoothstep(corner * 0.3, corner * 0.75, at.y);
		line = is_corner ? corner * (1.0 - atan(left.y, left.x)) : corner * (2.0 - 0.5 * PI) - inside;
		inside = is_corner ? corner - length(left) : at.y;
		cooled = mix(inside, cooled, dark);
	}
	float born = clock * 1.5 + 40.0;
	float part = fract(born);
	float row = floor(born);
	vec2 tongue;
	float outline = inside;
	if (inside < DEEPEST) {
		outline = min(min(rim(line, inside, -part, row, tongue), rim(line, inside, 1.0 - part, row + 1.0, tongue)), min(rim(line, inside, 2.0 - part, row + 2.0, tongue), DEEPEST - 2.0));
		if (inside < outline) {
			discard;
		}
	}
	float heat = 1.5 * exp(-cooled / (hot * 0.6)) + 0.3 * exp(-cooled / hot);
	// the glass is thin, what burns behind it shines through
	for (int j = ROWS - 1; j >= 0; j--) {
		float place = float(j) - part;
		float behind = inside - rim(line, inside, place, row + float(j), tongue);
		if (behind < 0.0) {
			continue;
		}
		float fresh = min(1.0, (float(ROWS) - 1.0 - place) / 3.0);
		float kind = floor(hash(vec2(tongue.x, row + float(j))) * KINDS);
		float petal = texture(petals, vec2((tongue.y * 0.46 + 0.5 + kind) / KINDS, 0.04 + behind / (160.0 + 90.0 * tongue.x))).r;
		heat = heat * (1.0 - 0.35 * fresh) + fresh * (1.0 * petal * exp(-behind / 90.0) + 0.1 * exp(-behind / 3.0));
	}
	float glow = (1.0 - exp(-heat * 1.7)) * (0.5 + 0.75 * exp(-cooled / hot)) * (1.0 - 0.8 * dark);
	int level = clamp(int(floor(glow * 9.0 + bayer(at) - 0.5)), 0, 8);
	COLOR = inside - outline < 2.0 && inside < DEEPEST ? edge : ramp[level];
}
