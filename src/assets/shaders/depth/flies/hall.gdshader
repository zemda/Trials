shader_type canvas_item;

// drawn with every lamp on, `power` says which of them are: seven along the hall, then what comes last
uniform float power[9];
// where on the picture the first lamp hangs and where the seventh
uniform vec2 span = vec2(0.0, 1.0);
// one of the last alone, -1 is lit by the seven
uniform int only = -1;
uniform vec3 night : source_color = vec3(0.17, 0.18, 0.26);
// px who sits in it gets up, and the lamp the wave has come to
uniform float up = 0.0;
uniform float wave = -1.0;
// px from one head to the next, they nod
uniform float seat = 0.0;

varying float along;

void vertex() {
	along = (UV.x - span.x) / (span.y - span.x) * 6.0;
}

float lit() {
	float sum = 0.0;
	float all = 0.0;
	for (int i = 0; i < 7; i++) {
		float near = exp(-(along - float(i)) * (along - float(i)) * 1.3);
		sum += near * power[i];
		all += near;
	}
	return sum / max(all, 0.0001);
}

void fragment() {
	float lift = up * smoothstep(0.0, 1.0, wave - along);
	if (seat > 0.0) {
		float who = fract(sin(floor(UV.x / TEXTURE_PIXEL_SIZE.x / seat + 0.5) * 12.9898) * 43758.5453);
		lift -= step(0.9, sin(TIME * (0.4 + 0.7 * who) + who * 40.0));
	}
	vec4 seen = texture(TEXTURE, UV + vec2(0.0, round(lift) * TEXTURE_PIXEL_SIZE.y));
	COLOR = vec4(seen.rgb * mix(night, vec3(1.0), only < 0 ? lit() : power[only]), seen.a);
}
