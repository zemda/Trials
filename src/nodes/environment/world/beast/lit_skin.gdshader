shader_type canvas_item;

uniform sampler2D slack : source_color, filter_nearest;
uniform sampler2D tight : source_color, filter_nearest;
// px from its left end
uniform float length = 224.0;
uniform vec2 bright;
uniform float sag = 24.0;
uniform vec4 glow : source_color = vec4(1.0, 0.5, 0.2, 0.3);

const float TAUT = 9.0;
const float SHINES = 40.0;

varying vec2 place;

float belly(float x, float from, float to) {
	float t = clamp((x - from) / max(to - from, 1.0), 0.0, 1.0);
	return min(sag, (to - from) * 0.28) * 4.0 * t * (1.0 - t);
}

void vertex() {
	place = VERTEX;
}

void fragment() {
	vec2 at = floor(place);
	vec2 lit = clamp(bright, vec2(0.0), vec2(length));
	float hangs = at.x < lit.x ? belly(at.x, 0.0, lit.x) : at.x > lit.y ? belly(at.x, lit.y, length) : 0.0;
	at.y -= floor(hangs + 0.5);
	float firm = smoothstep(0.0, 12.0, min(at.x - bright.x, bright.y - at.x));
	float centre = 1.0 - abs(2.0 * at.x - bright.x - bright.y) / max(bright.y - bright.x, 1.0);
	vec4 loose = at.y < 0.0 ? vec4(0.0) : textureLod(slack, (at + 0.5) / vec2(textureSize(slack, 0)), 0.0) * step(at.y + 1.0, float(textureSize(slack, 0).y));
	vec4 taut = at.y < 0.0 ? vec4(0.0) : textureLod(tight, (at + 0.5) / vec2(textureSize(tight, 0)), 0.0) * step(at.y + 1.0, float(textureSize(tight, 0).y));
	taut.rgb *= mix(0.62, 1.06, smoothstep(0.0, 0.7, centre));
	float falls = clamp((at.y - TAUT) / (SHINES - TAUT), 0.0, 1.0);
	taut = at.y > TAUT ? vec4(glow.rgb, glow.a * (1.0 - falls) * (1.0 - falls) * centre) : taut;
	COLOR = mix(loose, taut, firm);
}
