shader_type canvas_item;
render_mode unshaded, blend_disabled;

// a rag held at its right end, the draught throws the free one about
uniform vec4 tones[64] : source_color;
uniform bool named = false;
uniform float flutter = 6.0;
uniform float quick = 7.0;

void fragment() {
	vec2 at = UV / TEXTURE_PIXEL_SIZE;
	float loose = 1.0 - UV.x;
	float wave = sin(at.x * 0.052 + TIME * quick) + 0.5 * sin(at.x * 0.021 + at.y * 0.03 + TIME * quick * 0.61);
	at.y += flutter * loose * wave;
	ivec2 texel = ivec2(floor(at));
	if (texel.y < 0 || texel.y >= textureSize(TEXTURE, 0).y) {
		discard;
	}
	vec4 own = texelFetch(TEXTURE, texel, 0);
	if (named) {
		own = tones[int(own.r * 255.0 + 0.5)];
	}
	if (own.a < 0.5) {
		discard;
	}
	own.rgb *= 1.0 + 0.16 * loose * cos(at.x * 0.052 + TIME * quick);
	COLOR = vec4(own.rgb, 1.0);
}
