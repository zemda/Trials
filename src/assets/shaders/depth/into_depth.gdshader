shader_type canvas_item;
render_mode skip_vertex_transform;

#include "res://assets/shaders/depth/depth_view.gdshaderinc"

// an arm between something on the play plane, where its picture begins, and the plane its node lives on, where it ends
uniform float plane_scale = 0.94;

void vertex() {
	vec2 center = (view_to_world(SCREEN_MATRIX, CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	vec2 at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	VERTEX = center + (at - center) * mix(1.0 / plane_scale, 1.0, UV.x);
}
