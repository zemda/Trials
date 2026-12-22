shader_type canvas_item;

uniform float end = 2000.0;
uniform float soft = 80.0;

varying float along;

void vertex() {
	along = VERTEX.x;
}

void fragment() {
	COLOR.a *= smoothstep(0.0, soft, end - along);
}
