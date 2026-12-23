shader_type canvas_item;
render_mode unshaded, blend_add;
// light out of a lamp or through a hole, from the upper edge of the quad to the lower one, dust moves in it

uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.5);
uniform float strength = 0.3;
// left and right border at the upper end, then at the lower one, parts of the quad
uniform vec4 borders = vec4(0.0, 1.0, 0.0, 1.0);
// how much of its width is soft, left and right
uniform vec2 soft = vec2(0.1, 0.1);
// brighter along the borders
uniform float rim = 0.5;
// what is left of it at the lower end
uniform float remains = 0.4;

void fragment() {
	vec2 ends = mix(borders.xy, borders.zw, UV.y);
	float across = (UV.x - ends.x) / max(ends.y - ends.x, 0.001);
	float inside = smoothstep(0.0, soft.x, across) * smoothstep(0.0, soft.y, 1.0 - across);
	float side = abs(across * 2.0 - 1.0);
	float rays = 0.88 + 0.12 * sin(across * 21.0 + 2.0 * sin(across * 8.0 + TIME * 0.35));
	float light = inside * (1.0 + rim * smoothstep(0.55, 0.9, side)) * rays * mix(1.0, remains, UV.y);
	COLOR = vec4(tint, light * strength * COLOR.a);
}
