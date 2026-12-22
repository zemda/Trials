shader_type canvas_item;
render_mode unshaded;
// the faces of a wall that is seen from its cut edge: each goes back from the edge to a plane behind
// and shows only while it looks towards the middle of the view

// along it from the foot to the top, outside over inside, both from the cut backwards
uniform sampler2D faces : filter_nearest, repeat_disable;
// in px of the rect
uniform vec2 foot = vec2(506.0, 76.0);
uniform float tall = 416.0;
uniform float thick = 16.0;
// scale of the plane where it ends
uniform float far : hint_range(0.5, 1.0) = 0.82;
// where the light goes
uniform vec2 storm = vec2(0.55, 0.83);
uniform vec3 air : source_color = vec3(0.07, 0.19, 0.13);

varying vec2 at;
varying flat vec2 middle;
varying flat float light;

void vertex() {
	at = VERTEX - foot;
	middle = (inverse(SCREEN_MATRIX * CANVAS_MATRIX * MODEL_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy - foot;
	vec2 looks = normalize((MODEL_MATRIX * vec4(0.0, sign(middle.y), 0.0, 0.0)).xy);
	light = 0.62 + 0.62 * max(-dot(looks, storm), 0.0);
}

void fragment() {
	float side = sign(middle.y);
	float nearer = (at.y - middle.y) / (0.5 * thick * side - middle.y);
	float back = (1.0 / nearer - 1.0) / (1.0 / far - 1.0);
	float along = -(middle.x + (at.x - middle.x) / nearer) / tall;
	float wide = fwidth(back) * 0.25;
	vec4 seen = vec4(0.0);
	for (float i = -1.5; i < 2.0; i++) {
		seen += texture(faces, vec2(along, (clamp(back + i * wide, 0.0, 0.999) + (side > 0.0 ? 0.0 : 1.0)) * 0.5));
	}
	bool on_it = abs(middle.y) > 0.5 * thick && nearer > 0.0 && back >= 0.0 && back <= 1.0 && along >= 0.0 && along <= 1.0 && seen.a >= 2.0;
	COLOR = on_it ? vec4(mix(seen.rgb / seen.a * light, air, 0.4 * back), 1.0) : vec4(0.0);
}
