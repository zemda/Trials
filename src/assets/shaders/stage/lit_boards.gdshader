shader_type canvas_item;
render_mode blend_add;
// the light that lies on the boards, seen as the thickness of the blocks
#include "res://assets/shaders/stage/boards.gdshaderinc"

uniform sampler2D grain : filter_nearest, repeat_enable;
uniform float back_scale = 0.88;
// px from the front edge to the wall
uniform float depth = 46.0;

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	eye = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 reach = (place - eye) * (1.0 / back_scale - 1.0);
	float back = -place.y / reach.y;
	float along = floor(place.x + reach.x * back);
	if (back > 1.0 || along < corner.x) {
		discard;
	}
	vec2 size = vec2(textureSize(grain, 0));
	vec4 wood = texture(grain, (vec2(along, floor(back * size.y)) + 0.5) / size);
	float lit = on_boards(along + 0.5, (back - 0.5) * depth);
	lit = floor(lit * light_steps + lamp_dither(vec2(along, floor(back * size.y)))) / light_steps;
	COLOR = vec4(lamp_color * lit * gain * (wood.a > 0.5 ? wood.r : 0.5), 1.0);
}
