shader_type canvas_item;

uniform float radius = 0.0;
uniform float soft = 320.0;
uniform vec2 size = vec2(2000.0);

void fragment() {
	COLOR.a *= smoothstep(radius - soft, radius, length((UV - 0.5) * size));
}
