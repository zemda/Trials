shader_type canvas_item;
// red and green of the picture say where the bone looks, blue how bright it is

#include "res://assets/shaders/lamp/lamp.gdshaderinc"

uniform vec3 color : source_color = vec3(0.90, 0.83, 0.70);
uniform float shine = 0.25;
// a light from above on its upper edge, strongest there, down to its rest at the end of its reach
uniform vec3 rim_color : source_color = vec3(1.0, 0.66, 0.26);
uniform vec2 rim_from = vec2(0.0);
uniform float rim_reach = 420.0;
uniform float rim_power = 0.0;
// how far it points at the viewer, its lower end first
instance uniform float lean = 0.0;
// px in front of the player
instance uniform float depth = 0.0;

const float RIM_REST = 0.3;

varying vec2 place;
varying vec2 right;
varying vec2 down;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	right = normalize((MODEL_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xy);
	down = normalize((MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xy);
}

void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	if (paint.a < 0.5) {
		discard;
	}
	vec3 own = facing_viewer(paint.rg);
	float upright = sqrt(1.0 - lean * lean);
	vec3 normal = vec3(right * own.x + down * (own.y * upright - own.z * lean), own.y * lean + own.z * upright);
	vec3 light = lamplight(place, depth, normal, lamp_dither(floor(UV / TEXTURE_PIXEL_SIZE)));
	vec3 half_way = normalize(normalize(lamp - vec3(place, depth)) + vec3(0.0, 0.0, 1.0));
	float gloss = pow(max(dot(normal, half_way), 0.0), 18.0) * shine;
	float rim = rim_power * smoothstep(0.45, 0.95, -normal.y) * mix(RIM_REST, 1.0, max(1.0 - distance(place, rim_from) / rim_reach, 0.0));
	rim = floor(rim * light_steps + lamp_dither(floor(UV / TEXTURE_PIXEL_SIZE))) / light_steps;
	COLOR = vec4(color * paint.b * light * (1.0 + gloss) + rim_color * rim * (0.35 + 0.65 * paint.b), 1.0);
}
