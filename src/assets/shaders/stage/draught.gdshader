shader_type canvas_item;
render_mode unshaded;
// a drape tied up at its side, a draught goes along behind it

uniform float sway = 5.0;
uniform float quick = 0.55;
uniform float fold = 0.045;
// where the cord holds it, 0 at the bar, 1 at the hem
uniform float tied = 0.63;
// px of the picture that are cloth
uniform float cloth = 137.0;

void fragment() {
	vec2 texel = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 at = floor(UV * texel);
	float loose = UV.y < tied ? 0.7 * sin(PI * UV.y / tied) : (UV.y - tied) / (1.0 - tied);
	float gust = 0.65 + 0.35 * sin(TIME * quick * 0.37);
	float wave = sin(TIME * quick * 1.9 - UV.y * 5.0) + 0.4 * sin(TIME * quick * 4.1 + at.x * 0.041);
	at.x += round(sway * loose * gust * (wave - 0.5) * (at.x / cloth + 0.2));
	if (at.x < 0.0 || at.x >= cloth) {
		discard;
	}
	vec4 own = texelFetch(TEXTURE, ivec2(at), 0);
	if (own.a < 0.5) {
		discard;
	}
	COLOR = vec4(own.rgb * COLOR.rgb * (1.0 + 0.16 * loose * cos(at.x * fold * 3.0 - TIME * quick * 2.6)), COLOR.a);
}
