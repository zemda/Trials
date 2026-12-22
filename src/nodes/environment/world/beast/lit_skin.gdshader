shader_type canvas_item;

uniform float length = 224.0;
uniform vec2 bright;
uniform float sag = 22.0;
uniform float edge = 20.0;
uniform vec4 skin : source_color = vec4(0.36, 0.12, 0.11, 1.0);
uniform vec4 rim : source_color = vec4(0.95, 0.72, 0.5, 1.0);

varying float firm;

void vertex() {
	float x = VERTEX.x;
	firm = smoothstep(bright.x - edge, bright.x + edge * 0.2, x) * (1.0 - smoothstep(bright.y - edge * 0.2, bright.y + edge, x));
	// it is sewn on every few tiles
	float hangs = abs(sin(x / length * PI)) * 0.5 + abs(sin(x / 37.0)) * 0.5;
	hangs *= smoothstep(0.0, 24.0, min(x, length - x));
	float down = MODEL_MATRIX[1][1] < 0.0 ? -1.0 : 1.0;
	VERTEX.y = (down < 0.0 ? 6.0 - VERTEX.y : VERTEX.y);
	VERTEX.y = down < 0.0 ? VERTEX.y - 6.0 - hangs * sag * (1.0 - firm) : VERTEX.y + hangs * sag * (1.0 - firm);
}

void fragment() {
	COLOR = mix(skin, rim, firm * (1.0 - smoothstep(0.25, 0.6, UV.y / 6.0)) + (1.0 - firm) * 0.12);
}
