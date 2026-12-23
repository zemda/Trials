shader_type canvas_item;
render_mode unshaded;

// s the world has gone on
uniform float clock = 0.0;
// px it goes to the side and down, there and back in so many seconds
uniform vec2 moves = vec2(6.0, 2.0);
uniform float seconds = 4.0;
uniform float ahead = 0.0;
// texels its line rises and falls
uniform float ripples = 1.6;
// texels per s it runs on to the side
uniform float runs = 0.0;
// how much brighter and darker the foam gets that runs down
uniform float falls = 0.0;
uniform vec3 tint : source_color = vec3(1.0);
// px where it begins and where all of it is there
uniform vec2 shore = vec2(-2e5, -1e5);

varying float along;

void vertex() {
	float turn = TAU * (clock / seconds + ahead);
	along = VERTEX.x;
	VERTEX += round(moves * vec2(sin(turn), cos(turn)));
}

float hash(float n) {
	return fract(sin(n * 127.1 + 311.7) * 43758.5453);
}

void fragment() {
	ivec2 size = textureSize(TEXTURE, 0);
	vec2 at = floor(UV * vec2(size));
	float swell = 0.6 * sin(at.x * 0.052 - clock * 2.3) + 0.4 * sin(at.x * 0.021 + clock * 1.4);
	int row = int(at.y + floor(ripples * swell + 0.5));
	int column = int(mod(at.x + floor(runs * clock), float(size.x)));
	vec4 own = texelFetch(TEXTURE, ivec2(column, clamp(row, 0, size.y - 1)), 0);
	if (own.a < 0.5) {
		discard;
	}
	float lane = floor(at.x * 0.5);
	float run = fract(hash(lane) * 7.0 + at.y * (0.003 + 0.004 * hash(lane + 9.0)) - clock * (0.7 + 0.6 * hash(lane + 3.0)));
	own.rgb *= mix(1.0, 0.62 + 0.9 * run * run, falls * smoothstep(0.02, 0.30, own.g));
	COLOR = vec4(own.rgb * tint, COLOR.a * smoothstep(shore.x, shore.y, along));
}
