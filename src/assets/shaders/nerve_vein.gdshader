shader_type canvas_item;
render_mode unshaded;

// in lengths of the texture
uniform float head = 100000.0;
uniform float tail = 5.0;
uniform vec4 rest : source_color = vec4(0.5, 0.42, 0.46, 1.0);
uniform vec4 flash : source_color = vec4(1.0, 0.93, 0.9, 1.0);

varying float seen;

void vertex() {
	seen = COLOR.a;
}

void fragment() {
	float behind = head - UV.x;
	float lit = smoothstep(0.0, 0.1, behind) * exp(-behind / tail);
	vec4 skin = texture(TEXTURE, UV);
	COLOR = vec4(mix(rest.rgb, flash.rgb, lit) * skin.rgb, skin.a * mix(rest.a, 1.0, lit) * seen);
}
