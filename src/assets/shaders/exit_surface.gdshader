shader_type canvas_item;

uniform vec4 color : source_color;
uniform sampler2D noise : repeat_enable, filter_nearest;
uniform float flow = 4.0;
uniform float shimmer = 0.3;
uniform float rim = 0.7;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec2 texel = TEXTURE_PIXEL_SIZE;
	vec2 cell = floor(UV / texel);
	float n = texture(noise, (cell + vec2(0.0, floor(TIME * flow))) / 64.0).r;
	float glint = step(0.66, n) * 0.5 + step(0.72, n) * 0.5;
	float inner = step(0.5, texture(TEXTURE, UV + vec2(texel.x, 0.0)).a) * step(0.5, texture(TEXTURE, UV - vec2(texel.x, 0.0)).a)
			* step(0.5, texture(TEXTURE, UV - vec2(0.0, texel.y)).a);
	float pulse = 0.65 + 0.35 * sin(TIME * 2.2 - cell.y * 0.3);
	float lum = max(base.r, max(base.g, base.b));
	vec3 lit = base.rgb + color.rgb * (glint * shimmer * min(1.0, lum * 3.0) * base.a + (1.0 - inner) * rim * pulse);
	COLOR = vec4(lit, base.a);
}
