shader_type canvas_item;
render_mode unshaded;

#include "res://assets/shaders/depth/beat_light.gdshaderinc"

// the sheet it falls on, where the worm is the light of a beat does not come through
uniform sampler2D sheet : filter_nearest, repeat_disable;
uniform vec4 tones[64] : source_color;
// lengths of the drawing in a second
uniform float glide = 1.6;

varying vec2 texel;

void vertex() {
	texel = VERTEX;
}

void fragment() {
	int own = int(texelFetch(sheet, ivec2(texel), 0).r * 255.0 + 0.5);
	float along = UV.x - TIME * glide;
	float across = UV.y + 0.05 * sin(UV.x * 1.7 - TIME * 3.1);
	float shade = texture(TEXTURE, vec2(along, clamp(across, 0.01, 0.99))).a;
	COLOR = vec4(lit_from_behind(tones[own].rgb, 0.0, texel), own == 0 ? 0.0 : shade);
}
