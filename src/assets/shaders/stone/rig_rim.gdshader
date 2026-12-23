shader_type canvas_item;

// Only the edge of a figure, one pixel of the world outside of it.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 rim : source_color = vec4(1.0, 0.86, 0.45, 0.9);

varying flat vec2 per_px;

void vertex() {
	mat4 to_clip = SCREEN_MATRIX * CANVAS_MATRIX;
	per_px = vec2(length(to_clip[0].xy), length(to_clip[1].xy)) * 0.5;
}

float solid(vec2 at) {
	return step(0.5, textureLod(screen_texture, at, 0.0).a);
}

void fragment() {
	float round_it = max(max(solid(SCREEN_UV - vec2(per_px.x, 0.0)), solid(SCREEN_UV + vec2(per_px.x, 0.0))),
			max(solid(SCREEN_UV - vec2(0.0, per_px.y)), solid(SCREEN_UV + vec2(0.0, per_px.y))));
	COLOR = vec4(rim.rgb, rim.a * round_it * (1.0 - solid(SCREEN_UV)));
}
