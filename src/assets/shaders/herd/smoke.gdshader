shader_type canvas_item;
render_mode skip_vertex_transform;

#include "res://assets/shaders/herd/fog.gdshaderinc"

// px behind the play plane
instance uniform float depth = 0.0;
uniform vec3 fire : source_color = vec3(0.9, 0.5, 0.2);
uniform float strength = 0.8;

const vec2 FULL = vec2(170.0, 330.0);

// r how far it has risen, g another one for each chimney, b the bell in the house
varying flat vec4 part;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	view_center = center_of_view(SCREEN_MATRIX, CANVAS_MATRIX);
	part = COLOR;
	VERTEX = world;
}

void fragment() {
	float up = 1.0 - UV.y;
	float high = up * FULL.y;
	float seed = part.g * 17.0;
	float sways = (texture(fog_noise, vec2(seed + high * 0.0013 - TIME * 0.02, seed)).r - 0.5) * 84.0 * smoothstep(0.0, 0.7, up);
	// the wind has it where the still air ends
	float bends = max(up - 0.7, 0.0) / 0.3;
	float aside = (UV.x - 0.5) * FULL.x + 14.0 - sways * 0.55 - bends * bends * 70.0;
	float wide = 3.4 + 15.0 * up + 22.0 * bends;
	float puffs = texture(fog_noise, vec2(aside * 0.011 + seed, high * 0.0068 - TIME * 0.075)).r * 0.62 + texture(fog_noise, vec2(aside * 0.029 - seed, high * 0.019 - TIME * 0.14)).r * 0.38;
	float body = exp(-aside * aside / (wide * wide)) * smoothstep(0.3 + 0.22 * up, 0.74, puffs + 0.24);
	body *= smoothstep(part.r, part.r - 0.18, up) * (1.0 - smoothstep(0.55, 1.0, up)) * smoothstep(0.0, 0.03, up);
	float gone = 1.0 - exp(-max(depth, 0.0) / thick);
	vec3 color = fog_at(view_center.y - world.y, 0.0) * 1.5 + vec3(0.036, 0.043, 0.05) * (1.0 - gone * 0.7);
	color += fire * (0.4 + part.b) * exp(-high / 46.0) * (1.0 - gone * 0.6);
	float alpha = clamp(body * strength * (1.0 + part.b), 0.0, 1.0);
	COLOR = vec4(color, floor(alpha * 40.0 + grain(world)) / 40.0);
}
