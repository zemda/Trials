shader_type canvas_item;
render_mode unshaded;

#include "res://assets/shaders/depth/candle.gdshaderinc"

// a wall all light on comes from one lamp, px from its upper left corner
uniform vec2 lamp = vec2(0.0);
uniform float reach = 160.0;
uniform vec3 glow : source_color = vec3(1.0, 0.6, 0.35);
uniform vec3 dusk : source_color = vec3(0.16, 0.14, 0.2);
uniform float flicker = 0.07;
uniform float seed = 0.0;

varying flat float strength;

void vertex() {
	strength = burns(TIME + seed, flicker);
}

void fragment() {
	vec2 p = (UV / TEXTURE_PIXEL_SIZE - lamp) / reach;
	float near = strength / (1.0 + dot(p, p));
	COLOR.rgb = texture(TEXTURE, UV).rgb * (dusk + glow * near * near);
}
