#include "res://assets/shaders/stone/gaze_edge.gdshaderinc"

// his eyes on the sheet, and where he looks: from -1 to 1 while he turns
uniform vec2 eyes;
uniform float side = 1.0;
// what is left of the picture behind his back
uniform vec3 shade : source_color = vec3(0.3, 0.36, 0.5);

float looked_at(vec2 p) {
	return looked_at(p - eyes, side);
}
