shader_type canvas_item;

uniform vec2 middle;
uniform vec2 him;
uniform float reach = 144.0;
uniform float soft = 40.0;
uniform float own = 26.0;
uniform float dark = 0.97;
uniform bool is_shaft = true;

varying vec2 place;

void vertex() {
	place = VERTEX;
}

void fragment() {
	float away = is_shaft ? abs(place.x - middle.x) : distance(place, middle);
	float shade = smoothstep(reach - soft, reach, away);
	shade = min(shade, smoothstep(own * 0.4, own, distance(place, him)));
	shade *= smoothstep(0.0, 0.06, min(UV.x, 1.0 - UV.x));
	COLOR = vec4(0.01, 0.008, 0.012, dark * shade);
}
