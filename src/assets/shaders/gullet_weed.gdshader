shader_type canvas_item;

// what grows out of the acid and leans, and the vapour over it

uniform sampler2D noise : repeat_enable, filter_linear;
uniform sampler2D weed : source_color, repeat_enable, filter_nearest;
uniform vec4 vapour : source_color;
// px the tips give way
uniform float bend = 30.0;
// px
instance uniform vec2 extent = vec2(640.0, 100.0);
instance uniform float deep = 56.0;
// -1 to 1
instance uniform float lean = 1.0;
instance uniform float falls = 0.0;

void fragment() {
	vec2 at = floor(UV * extent);
	float high = extent.y - 1.0 - at.y;
	float up = high / 100.0;
	float shift = lean * bend * pow(max(up - 0.15, 0.0), 1.6) * 1.3 + 1.6 * up * sin(TIME * 1.7 + at.x * 0.03);
	vec4 blade = texture(weed, vec2((at.x - floor(shift)) / 240.0, 1.0 - (high + 0.5) / 100.0));
	float over = clamp((high - deep) / (extent.y - deep), 0.0, 1.0);
	float haze = vapour.a * (1.0 - over) * (1.0 - over) * (0.4 + 1.2 * texture(noise, vec2(at.x / 300.0 - TIME * 0.02, high / 120.0 - TIME * 0.05)).r);
	COLOR = mix(vec4(vapour.rgb, haze), vec4(blade.rgb, 1.0), blade.a * step(high, 99.0));
	COLOR.a *= 1.0 - smoothstep(0.1, 0.4, falls);
}
