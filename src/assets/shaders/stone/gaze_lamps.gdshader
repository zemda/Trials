shader_type canvas_item;
render_mode unshaded, blend_add;

// Lamps that burn behind his back. The drawing holds one number, from the glow on the walls to the flame itself.
instance uniform float look = 1.0;
instance uniform vec2 eyes;
// -1 or 1, on the way between them while he turns
instance uniform float side = 1.0;
// what is left of them where he looks
instance uniform float awake = 0.0;
// texels that breathe together, 0 for one lamp that fills the drawing
instance uniform float house = 13.0;

uniform vec3 flame : source_color = vec3(1.0, 0.83, 0.52);
uniform vec3 glow : source_color = vec3(0.95, 0.62, 0.32);

const float SOFT = 46.0;
const float LEAN = 0.24;
const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
const float STEPS = 40.0;

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float light = texture(TEXTURE, UV).r;
	if (light == 0.0) {
		discard;
	}
	vec2 away = place - eyes;
	float seen = smoothstep(-SOFT, SOFT, away.x * side - abs(away.y) * LEAN * abs(side) + SOFT * 0.5);
	vec2 texel = floor(UV / TEXTURE_PIXEL_SIZE);
	vec2 lamp = vec2(0.0);
	if (house > 0.0) {
		lamp = floor(texel / house);
	} else {
		ivec2 cell = ivec2(mod(texel, 4.0));
		light = floor(light * STEPS + (BAYER[cell.y * 4 + cell.x] + 0.5) / 16.0) / STEPS;
	}
	float own = fract(sin(dot(lamp, vec2(12.9898, 78.233))) * 43758.5453);
	float breath = 1.0 - 0.14 * (0.5 + 0.5 * sin(TIME * (0.7 + own * 1.6) + own * 40.0));
	COLOR = vec4(mix(glow, flame, smoothstep(0.3, 0.8, light)) * light * look * mix(1.0, awake, seen) * breath, 1.0);
}
