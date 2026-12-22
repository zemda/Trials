shader_type canvas_item;

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 silver = vec3(0.52, 0.6, 0.74) * (0.55 + 0.55 * l) * smoothstep(0.0, 0.25, l);
	COLOR = vec4(mix(c.rgb, silver, 0.9), c.a);
}
