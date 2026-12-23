shader_type canvas_item;

// lengths of the texture a second
uniform float pace = 0.1;

varying vec4 tone;

void vertex() {
	tone = COLOR;
}

void fragment() {
	COLOR = vec4(texture(TEXTURE, UV - vec2(0.0, fract(TIME * pace))).rgb * tone.rgb, 1.0);
}
