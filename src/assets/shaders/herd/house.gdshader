shader_type canvas_item;
render_mode skip_vertex_transform;

#include "res://assets/shaders/herd/fog.gdshaderinc"
#include "res://assets/shaders/herd/window_light.gdshaderinc"

// px behind the play plane
instance uniform float depth = 0.0;
// 1 asleep, its windows are dead
instance uniform float dark = 0.0;
instance uniform float waterline = 0.0;

// the white edge and the rings on the water
uniform vec3 edge_color : source_color = vec3(0.78, 0.86, 0.84);

// r what shines and above 1 flares, g upside down in the water, b plain in the colour of the edge
varying flat vec4 part;
const vec3 BEFORE = vec3(0.012, 0.02, 0.024);
const float BEFORE_ALPHA = 0.4;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	view_center = center_of_view(SCREEN_MATRIX, CANVAS_MATRIX);
	part = COLOR;
	VERTEX = world;
}

void fragment() {
	float size = EYE / (EYE + depth);
	vec2 there = view_center + (world - view_center) / size;
	float under = max(world.y - waterline, 0.0);
	vec2 uv = UV;
	if (part.g > 0.5) {
		float sway = sin(under * 0.47 / size - TIME * 2.6) * 0.5 + sin(under * 0.17 / size + TIME * 1.7);
		uv += dFdx(UV) / dFdx(world.x) * sway * min(under * 0.05, 1.8);
	}
	vec4 paint = texture(TEXTURE, uv);
	if (paint.a < 0.02 || (part.g > 0.5 && world.y < waterline)) {
		discard;
	}
	if (part.b > 0.5) {
		paint.rgb = edge_color;
	}
	float noise = shreds(there, TIME);
	float up = view_center.y - world.y;
	float gone = 1.0 - exp(-max(depth, 0.0) / thick);
	float low = smoothstep(90.0 * size, 0.0, abs(waterline - world.y)) * 0.42;
	float veil = clamp(gone + (low + noise * 0.42) * (0.25 + gone) * (1.0 - gone * 0.6) + noise * gone * (1.0 - gone) * 1.5, 0.0, 1.0);
	veil = floor(veil * 30.0 + grain(world)) / 30.0;
	vec3 fog = fog_at(up, noise * 14.0);
	if (part.g > 0.5) {
		// what is mirrored fades into the water it lies on, not into the air
		fog = water_at(vec2(world.x - view_center.x, up), (view_center.y - waterline) / size, TIME, 0.5);
		veil = mix(veil, 1.0, 0.35);
	}
	vec3 color = mix(paint.rgb, vec3(dot(paint.rgb, vec3(0.3, 0.6, 0.1)) * 0.5), dark);
	float alpha = paint.a * part.a;
	if (part.r > 0.5) {
		float flare = part.r - 1.0;
		color *= 1.0 + flare * 0.9;
		alpha *= paint.a < 0.9 ? 1.0 + flare * 1.4 : 1.0;
		color = mix(color, fog + color * 0.55, veil * 0.62);
	} else {
		if (shine > 0.0 && part.g < 0.5) {
			// it stands in the light that falls out of the windows
			color += color * window_color * window_light(world) * shine * LIT * smoothstep(lit_from, lit_from + 90.0, depth) * smoothstep(0.0, 70.0 * size, waterline - world.y);
		}
		color = mix(color, fog, veil);
	}
	if (part.g > 0.5) {
		alpha *= part.r > 0.5 ? 0.62 * smoothstep(210.0, 20.0, under) : 0.78 * smoothstep(170.0, 0.0, under);
		alpha *= 1.0 - gone * 0.6;
	}
	// it stands between him and the eye
	float before = clamp(-depth / 150.0, 0.0, 1.0);
	COLOR = vec4(mix(color, BEFORE, before), alpha * mix(1.0, BEFORE_ALPHA, before));
}
