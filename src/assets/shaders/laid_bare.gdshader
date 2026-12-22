shader_type canvas_item;
// flesh laid bare in the ground, it goes under at its sides

// share of its height over which it comes up
uniform float steep = 0.25;

// px over which it goes under: left, top, right, bottom
instance uniform vec4 under = vec4(0.0);
// how far it has come up, from above downwards
instance uniform float front : hint_range(0.0, 1.25) = 1.25;

void fragment() {
	vec4 way = smoothstep(vec4(0.0), max(under, vec4(0.001)), vec4(UV, 1.0 - UV) / TEXTURE_PIXEL_SIZE.xyxy);
	COLOR.a *= way.x * way.y * way.z * way.w * (1.0 - smoothstep(front - steep, front, UV.y));
}
