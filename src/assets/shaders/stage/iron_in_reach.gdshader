shader_type canvas_item;

// told by the hook point: he can reach it or hangs on it, he has just caught it
uniform float highlight : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec3 shine : source_color = vec3(0.62, 0.86, 0.88);

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	float light = dot(art.rgb, vec3(0.3, 0.59, 0.11));
	art.rgb *= 1.0 + 0.9 * highlight;
	art.rgb += shine * highlight * smoothstep(0.25, 0.8, light) * 0.5;
	COLOR = vec4(mix(art.rgb, vec3(1.0), flash * 0.6), art.a) * COLOR;
}
