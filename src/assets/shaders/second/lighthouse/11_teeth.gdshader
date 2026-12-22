shader_type canvas_item;
render_mode skip_vertex_transform, unshaded;
// a row of the jaw. It belongs to the view, and shut it has met where he is. Red in its picture is the storm's light on it, green the lamp's, blue tells tooth from gum

uniform float open = 1.0;
uniform vec2 meet;
uniform vec2 lamp;
uniform float heading;
uniform float power = 0.0;
uniform float bare = 0.0;
// 1 hangs from above, -1 stands from below
uniform float way = 1.0;
// px its tips are off the middle of the view, and how far past him they have gone in the end
uniform float rest = 200.0;
uniform float past = 14.0;
// px the corners of the mouth come in
uniform float bend = 60.0;
// over 1 it comes before the others
uniform float early = 1.0;
uniform float shift = 0.0;
// px of plain gum behind the picture, only for the row that hides the others
uniform float gum = 0.0;
// in front of him, so it stays a shadow
uniform bool is_near = false;

// slopes off the middle of the beam: ahead of it, and where a tooth has stopped glowing after it has passed
const float LEAD = 0.13;
const float GLOW = 1.26;

varying vec2 world;
varying float down;
varying flat vec2 beam_way;

void vertex() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	float still = pow(open, early);
	vec2 middle = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	// while he stands only the lamp shows any of it
	down = mix(bare > 0.0 ? -gum : -min(gum, 110.0), size.y + bend * open, UV.y);
	beam_way = vec2(cos(heading), sin(heading));
	world = vec2(middle.x, mix(meet.y, middle.y, still)) + vec2((UV.x - 0.5) * size.x + shift, (down - size.y - mix(-past, rest, still)) * way);
	VERTEX = world;
}

float bayer(vec2 at) {
	vec2 near = floor(mod(at, 4.0));
	vec2 wide = floor(near * 0.5);
	return fract(wide.x * 0.5 + wide.y * wide.y * 0.75) * 0.25 + fract(near.x * 0.5 + near.y * near.y * 0.75) + 0.03125;
}

void fragment() {
	float side = UV.x * 2.0 - 1.0;
	float line = down - bend * open * side * side;
	vec4 made = texture(TEXTURE, vec2(UV.x, clamp(line * TEXTURE_PIXEL_SIZE.y, 0.002, 0.999)));
	if (made.a < 0.5) {
		discard;
	}
	float order = bayer(world);
	vec2 ray = world - lamp;
	float off = length(ray);
	float along = dot(ray, beam_way);
	float slope = (ray.y * beam_way.x - ray.x * beam_way.y) / max(along, 0.001);
	float beam = along > 0.0 ? smoothstep(-LEAD, -LEAD * 0.4, slope) * (1.0 - smoothstep(LEAD * 0.5, GLOW, slope)) * exp(-off / 900.0) : 0.0;
	float warm = floor(clamp(power * max(beam, 1.25 * exp(-off / 120.0)), 0.0, 1.0) * 6.0 + order) / 6.0;
	if (!is_near && max(warm, bare) == 0.0) {
		discard;
	}
	if (line < 0.0) {
		// the palate
		float fold = line + 20.0 * side * side + 5.0 * sin(UV.x * 21.0) + 3.0 * sin(UV.x * 57.0 + line * 0.02);
		float ridge = pow(abs(sin(fold * 0.052)), 5.0) * (0.75 + 0.25 * sin(UV.x * 34.0 + fold * 0.11)) * exp(line / 260.0);
		made.rg = max(made.rg, floor(vec2(0.62, 0.95) * ridge * 7.0 + order) / 7.0);
	}
	bool fang = made.b > 0.65;
	vec3 storm = fang ? mix(vec3(0.016, 0.046, 0.036), vec3(0.46, 0.72, 0.58), made.r) : mix(vec3(0.008, 0.022, 0.017), vec3(0.10, 0.21, 0.16), made.r);
	vec3 lit = fang ? mix(vec3(0.17, 0.10, 0.045), vec3(1.0, 0.91, 0.66), made.g) : mix(vec3(0.075, 0.018, 0.014), vec3(0.50, 0.16, 0.10), made.g);
	COLOR = is_near ? vec4(mix(storm * 0.34, lit * 0.42, warm), power) : vec4(mix(storm, lit, warm), max(warm, bare));
}
