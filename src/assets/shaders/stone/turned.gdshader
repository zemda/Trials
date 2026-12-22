shader_type canvas_item;

// Skin that turns to stone outwards from one point, with a last rim of gold.

uniform sampler2D grain : repeat_enable, filter_nearest;
uniform vec3 marble : source_color = vec3(0.88, 0.84, 0.74);
uniform vec3 gold : source_color = vec3(1.0, 0.80, 0.32);
uniform float rim = 14.0;
// world place and px around it that are stone
instance uniform vec2 from;
instance uniform float turned = 0.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	vec2 cell = floor(world);
	float rough = textureLod(grain, cell / vec2(textureSize(grain, 0)), 0.0).r;
	float inside = turned - distance(cell, from) - rough * 30.0;
	float shade = dot(own.rgb, vec3(0.4, 0.4, 0.2));
	vec3 stone = marble * clamp(0.36 + shade * 2.9, 0.0, 1.25) * (0.78 + 0.44 * rough);
	vec3 skin = turned > 0.0 && inside < 0.0 && inside > -rim ? gold : own.rgb;
	COLOR = vec4(inside >= 0.0 ? stone : skin, own.a) * COLOR;
}
