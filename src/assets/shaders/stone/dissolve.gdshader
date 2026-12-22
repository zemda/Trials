shader_type canvas_item;

// A whole figure that goes to dust from the top, everything over the front is gone.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D grain : repeat_enable, filter_nearest;
uniform float ragged = 26.0;
uniform vec3 light : source_color = vec3(0.86, 0.85, 0.80);
// world y
instance uniform float front = -100000.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 own = textureLod(screen_texture, SCREEN_UV, 0.0);
	vec2 cell = floor(world);
	float rough = textureLod(grain, cell / vec2(textureSize(grain, 0)), 0.0).r;
	float over = front - cell.y + (rough - 0.5) * ragged * 2.0;
	if (own.a < 0.01 || over > 0.0) {
		discard;
	}
	COLOR = vec4(mix(own.rgb / own.a, light, smoothstep(-ragged, 0.0, over) * 0.8), own.a);
}
