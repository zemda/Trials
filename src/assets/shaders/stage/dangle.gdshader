shader_type canvas_item;
// a row of things on short chains, each swings for itself

// px of one of them
uniform float apart = 14.0;
// px at its lower end
uniform float swings = 1.2;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float nth = floor(at.x / apart);
	float aside = swings * sin(TIME * 1.9 + nth * 2.3) * at.y / 20.0;
	float inside = clamp(mod(at.x, apart) - aside, 0.0, apart - 0.01);
	COLOR = texture(TEXTURE, vec2((nth * apart + inside) * TEXTURE_PIXEL_SIZE.x, UV.y));
}
