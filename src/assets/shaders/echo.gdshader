shader_type canvas_item;

uniform vec4 rim_color : source_color = vec4(1.0, 0.165, 0.24, 1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;

varying vec4 tint;

float grain(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 texel = texture(TEXTURE, UV);
	vec2 step_size = TEXTURE_PIXEL_SIZE;
	vec4 shade;
	if (texel.a < 0.5) {
		float near = texture(TEXTURE, UV + vec2(step_size.x, 0.0)).a
				+ texture(TEXTURE, UV - vec2(step_size.x, 0.0)).a
				+ texture(TEXTURE, UV + vec2(0.0, step_size.y)).a
				+ texture(TEXTURE, UV - vec2(0.0, step_size.y)).a;
		shade = near > 0.5 ? rim_color : vec4(0.0);
	} else {
		shade = vec4(mix(vec3(1.0) - texel.rgb, rim_color.rgb, flash), 1.0);
	}
	if (dissolve > 0.0 && grain(floor(UV / step_size)) < dissolve) {
		shade.a = 0.0;
	}
	COLOR = vec4(shade.rgb * tint.rgb, shade.a * tint.a);
}
