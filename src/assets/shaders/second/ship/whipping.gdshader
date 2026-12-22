shader_type canvas_item;

// something long that a blast runs up: the picture of one piece of it goes on along a line that swings
uniform float clock = 0.0;
uniform sampler2D piece : filter_nearest, repeat_enable;
// px the line lies to the side at its foot, middle and top
uniform vec3 way = vec3(0.0);
uniform float swings = 12.0;
uniform float wave = 250.0;
uniform float seconds = 1.6;
// how much of it the foot swings, 0 where it is made fast
uniform float held = 0.35;
uniform float torn = 14.0;

varying vec2 at;

float beside(float y, float high) {
	float q = clamp(1.0 - y / high, 0.0, 1.0);
	float line = mix(mix(way.x, way.y, q), mix(way.y, way.z, q), q);
	return line + swings * mix(held, 1.0, q) * sin(TAU * (q * high / wave - clock / seconds));
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 size = fwidth(at) / fwidth(UV);
	vec2 p = floor(at) + 0.5;
	float x = p.x - beside(p.y, size.y) - size.x * 0.5;
	float slope = beside(p.y + 1.0, size.y) - beside(p.y - 1.0, size.y);
	vec2 wide = vec2(textureSize(piece, 0));
	float along = p.y + floor(x * slope * 0.5 + 0.5);
	// both ends are broken off, one rail higher than the other
	float gone = torn * (0.5 + 0.5 * sign(x)) + min(torn, 5.0) * fract(floor(p.x) * 0.618);
	if (abs(x) > wide.x * 0.5 || along < gone || along > size.y - torn + gone) {
		discard;
	}
	COLOR = texture(piece, vec2(floor(x + wide.x * 0.5) + 0.5, floor(along) + 0.5) / wide);
	if (COLOR.a < 0.5) {
		discard;
	}
}
