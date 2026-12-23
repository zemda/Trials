shader_type canvas_item;
render_mode unshaded, blend_disabled;
// a fire caught in the middle: white heat in its depth, small tongues that rise and die where it ends.
// A front of it is the right end of a rectangle, whichever way that is turned. With a radius it is a blast around its origin and the smoke that rolls out of it

uniform float clock = 0.0;
// two soft clouds without a seam, the small one is green
uniform sampler2D billows : filter_linear, repeat_enable;
// from soot to white heat
uniform vec4 ramp[10] : source_color;

group_uniforms front;
// the fire ends along the upper side of the rectangle as well
uniform bool ends = false;
uniform float corner = 48.0;
// px a gap between two tongues is deep
uniform float torn = 13.0;
// px it stays hot behind its front, and over which it cools down after them
uniform float hot = 90.0;
uniform float cools = 150.0;

group_uniforms blast;
uniform float radius = 0.0;
// how much further it gets upwards
uniform float rising = 0.35;
uniform float seed = 0.0;
// seconds from one flash to the next, 0 for a single one at 0
uniform float every = 0.0;

const vec3 SMOKE[5] = {vec3(0.031, 0.029, 0.028), vec3(0.056, 0.047, 0.043), vec3(0.09, 0.069, 0.058), vec3(0.142, 0.099, 0.073), vec3(0.223, 0.141, 0.09)};

varying vec2 texel;
// the way the flames lick, in the axes of the rectangle
varying flat vec2 lick;

void vertex() {
	texel = VERTEX;
	lick = normalize(vec2(0.8 - MODEL_MATRIX[0].y, -MODEL_MATRIX[1].y));
}

float bayer(vec2 at) {
	ivec2 c = ivec2(mod(at, 4.0));
	const float order[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};
	return (order[c.y * 4 + c.x] + 0.5) / 16.0;
}

// x goes across the flames, y the way they rise, 1 is once the picture
float flames(vec2 at, float time) {
	vec2 bent = texture(billows, vec2(at.x * 0.5, at.y * 0.9 - time * 0.155)).rg - 0.5;
	float big = texture(billows, vec2(at.x + bent.x * 0.32, at.y - time * 0.255 + bent.y * 0.1)).r;
	float small = texture(billows, vec2(at.x * 1.5 + bent.y * 0.16 + 0.5, at.y * 1.4 - time * 0.5 + bent.x * 0.2)).g;
	return mix(big, small, 0.36);
}

vec4 step_of(float heat, float order) {
	return ramp[int(clamp(floor(heat * 9.0 + order), 0.0, 9.0))];
}

void fragment() {
	vec2 at = floor(texel) + 0.5;
	float order = 0.5 + 0.7 * (bayer(at) - 0.5);
	if (radius <= 0.0) {
		float behind = (fwidth(texel) / fwidth(UV)).x - at.x;
		float inside = ends ? min(min(behind, at.y), corner - length(max(corner - vec2(behind, at.y), 0.0))) : behind;
		float flame = flames(vec2(dot(at, vec2(-lick.y, lick.x)) / 128.0, dot(at, lick) / 330.0), clock);
		float depth = inside - torn * smoothstep(0.85, 0.2, flame);
		if (depth < 0.0) {
			discard;
		}
		float cooled = mix(0.22, 1.0, exp(-max(behind - hot, 0.0) / cools));
		float core = 1.0 - exp(-depth / 24.0);
		float heat = (0.38 + 0.42 * core) * cooled + (flame - 0.5) * (0.45 + 0.6 * core) * (0.5 + 0.5 * cooled);
		COLOR = step_of(max(heat, 0.5 * exp(-depth / 14.0)) - 0.24 * exp(-depth / 1.2), order);
	} else {
		float away = length(at) / radius;
		float turn = atan(at.x, -at.y) / TAU * 2.0 + seed;
		float out_ = log(away * 5.0 + 1.0);
		bool once = every <= 0.0;
		float age = once ? clock : mod(clock + seed * every, every);
		if (age < 0.0) {
			discard;
		}
		float blow = (1.0 - exp(-age / 0.07)) * exp(-age / (once ? 0.13 : 1.5));
		float flash = exp(-age / 0.05);
		float shape = 1.0 + rising * (0.55 * -at.y + 0.15 * abs(at.x)) / (away * radius);
		// around the heart the way out has no width
		float flame = mix(texture(billows, at / 96.0 - vec2(seed, clock * 0.3)).r, flames(vec2(turn, out_ * 0.5 + seed), clock * 0.5), smoothstep(0.04, 0.42, away));
		float depth = ((once ? 0.4 * flash : 0.5) + (once ? 0.7 : 0.3) * blow) * shape * (0.62 + 0.76 * flame) - away;
		if (depth > 0.0) {
			float core = 1.0 - exp(-depth / 0.2);
			float heat = 0.26 + 0.36 * core + (flame - 0.5) * (0.4 + 0.5 * core);
			COLOR = step_of(heat + 0.6 * exp(-away / 0.13) + 0.55 * flash * exp(-away / 0.5), order);
		} else {
			// a puff is lit on the side of the heart
			vec2 big = vec2(turn + 0.3, out_ * 0.55 - clock * 0.05);
			vec2 small = vec2(turn * 2.0, out_ * 1.1 - clock * 0.08);
			float puff = mix(texture(billows, big).r, texture(billows, small).g, 0.38);
			float under = mix(texture(billows, big - vec2(0.0, 0.088)).r, texture(billows, small - vec2(0.0, 0.088)).g, 0.38);
			float size = once ? 0.9 - 0.6 * exp(-age / 0.2) : 0.74 + 0.26 * blow;
			if (size * shape * (0.62 + 0.85 * (puff - (once ? smoothstep(0.3, 2.4, age) * 1.8 : 0.0))) < away) {
				discard;
			}
			float glow = once ? 2.0 * exp(-age / 0.25) : 0.75 + flash;
			float lit = 0.3 + 2.0 * (puff - under) + glow * exp(depth / 0.16) - 0.25 * away;
			COLOR = vec4(SMOKE[int(clamp(floor(lit * 4.0 + order), 0.0, 4.0))], 1.0);
		}
	}
}
