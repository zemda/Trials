shader_type canvas_item;
// threads in the rock, a light runs through them from one spot, the same in both halls

uniform float age = 10.0;
uniform vec2 from;
uniform float mirror_sum = 1216.0;
uniform float speed = 2600.0;
uniform float fades = 3.2;
uniform vec3 limp : source_color = vec3(0.45, 0.39, 0.45);
uniform vec3 lit : source_color = vec3(0.97, 0.97, 1.0);

varying vec2 spot;

vec2 upright(vec2 at) {
	return vec2(at.x, min(at.y, mirror_sum - at.y));
}

void vertex() {
	spot = upright((MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy);
}

void fragment() {
	vec4 ink = texture(TEXTURE, UV);
	float since = age - distance(spot, upright(from)) / speed;
	float light = smoothstep(0.0, 0.03, since) * exp(-max(since, 0.0) * fades);
	COLOR = vec4(mix(limp, lit, light) * ink.r / 0.92, ink.a);
}
