shader_type canvas_item;

uniform sampler2D fill : filter_nearest, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 edge : source_color = vec4(1.0);

varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float ink = max(COLOR.r, max(COLOR.g, COLOR.b));
	vec3 rock = texture(fill, (floor(local) + 0.5) / vec2(textureSize(fill, 0))).rgb * tint.rgb;
	float colourless = 1.0 - smoothstep(0.08, 0.2, ink - min(COLOR.r, min(COLOR.g, COLOR.b)));
	vec3 lines = COLOR.rgb * mix(vec3(1.0), edge.rgb, colourless * smoothstep(0.5, 0.8, ink));
	COLOR.rgb = mix(rock, lines, smoothstep(0.1, 0.3, ink));
}
