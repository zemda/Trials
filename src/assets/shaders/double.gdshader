shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec4 edge : source_color = vec4(1.0, 0.165, 0.24, 1.0);
uniform vec4 hide : source_color = vec4(0.4, 0.3, 0.3, 1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;

varying vec4 tint;
varying vec2 world_pos;
varying flat vec2 cell_step;

float grain(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	tint = COLOR;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	mat4 world_to_clip = SCREEN_MATRIX * CANVAS_MATRIX;
	cell_step = vec2(length(world_to_clip[0].xy), length(world_to_clip[1].xy)) * 0.5 * 1.05;
}

/* the figure drawn into the group is the player's own: what is black in him takes the edge, what is white is hide */
void fragment() {
	vec4 raw = textureLod(screen_texture, SCREEN_UV, 0.0);
	vec4 paint = vec4(0.0);
	if (raw.a >= 0.5) {
		float around = min(
				min(textureLod(screen_texture, SCREEN_UV + vec2(cell_step.x, 0.0), 0.0).a,
						textureLod(screen_texture, SCREEN_UV - vec2(cell_step.x, 0.0), 0.0).a),
				min(textureLod(screen_texture, SCREEN_UV + vec2(0.0, cell_step.y), 0.0).a,
						textureLod(screen_texture, SCREEN_UV - vec2(0.0, cell_step.y), 0.0).a));
		bool ink = raw.r / raw.a < 0.5 || around < 0.5;
		paint = vec4(mix(ink ? edge.rgb : hide.rgb, edge.rgb, flash), 1.0);
	}
	if (dissolve > 0.0 && grain(floor(world_pos / 2.1)) < dissolve) {
		paint.a = 0.0;
	}
	COLOR = vec4(paint.rgb * tint.rgb, paint.a * tint.a);
}
