shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "res://assets/shaders/depth/coil_hide.gdshaderinc"

// radius of the hole against that of the wheel: as drawn, at rest, right after a beat
uniform float drawn = 0.3;
uniform float wide = 0.44;
uniform float tight = 0.33;

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 texel = floor(UV * size) + 0.5;
	vec2 out_of = (texel - size * 0.5) / (size.x * 0.5);
	float hole = mix(wide, tight, smoothstep(0.02, 0.2, age) * (1.0 - smoothstep(0.6, 1.7, age)));
	hole += 0.006 * sin(TIME * 0.9);
	float far = length(out_of);
	if (far < hole) {
		discard;
	}
	vec2 from = 0.5 + 0.5 * out_of / far * mix(drawn, 1.0, (far - hole) / (1.0 - hole));
	vec4 own = tone(texture(TEXTURE, from).r);
	if (own.a < 0.5) {
		discard;
	}
	COLOR = vec4(hide(own.rgb, texture(thin, from).rg, texel, vec2(0.0)), 1.0);
}
