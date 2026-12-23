shader_type canvas_item;

uniform float steep = 0.25;

instance uniform vec4 under = vec4(0.0);
instance uniform float front : hint_range(0.0, 1.25) = 1.25;

void fragment() {
	vec4 way = smoothstep(vec4(0.0), max(under, vec4(0.001)), vec4(UV, 1.0 - UV) / TEXTURE_PIXEL_SIZE.xyxy);
	COLOR.a *= way.x * way.y * way.z * way.w * (1.0 - smoothstep(front - steep, front, UV.y));
}
