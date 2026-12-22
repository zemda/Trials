shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "res://assets/shaders/depth/coil_hide.gdshaderinc"

// drawn shut: how low the slit hangs in the middle, how far each lid goes back, in texels
uniform float hang = 26.0;
uniform float reach = 125.0;
uniform float shuts = 0.12;
uniform float opens = 0.55;

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 texel = floor(UV * size) + 0.5;
	float aside = texel.x / size.x * 2.0 - 1.0;
	float slit = size.y * 0.5 + hang * (1.0 - aside * aside);
	float back = reach * (1.0 - smoothstep(0.0, shuts, age) * (1.0 - smoothstep(shuts + 0.06, shuts + opens, age)));
	float upper = texel.y + back;
	float lower = texel.y - back;
	if (upper > slit && lower < slit) {
		discard;
	}
	vec2 from = vec2(texel.x, upper <= slit ? upper : lower) / size;
	COLOR = vec4(hide(tone(texture(TEXTURE, from).r).rgb, texture(thin, from).rg, from * size, vec2(0.0)), 1.0);
}
