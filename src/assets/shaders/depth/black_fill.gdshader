shader_type canvas_item;

uniform sampler2D fill : filter_nearest, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float ink = max(COLOR.r, max(COLOR.g, COLOR.b));
	vec3 rock = texture(fill, (floor(world) + 0.5) / vec2(textureSize(fill, 0))).rgb * tint.rgb;
	COLOR.rgb = mix(rock, COLOR.rgb, smoothstep(0.1, 0.3, ink));
}
