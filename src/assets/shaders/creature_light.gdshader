shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
/* the light a creature carries and the dark it stands in, in steps on the pixels of the map, however the part they hang on is turned or scaled.
   colour is what comes on top of the wall behind, alpha the share of the wall that goes */

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
const float STEPS = 9.0;

varying flat vec2 middle;
varying flat vec2 reach;
varying vec2 world;

void vertex() {
	mat2 part = mat2(MODEL_MATRIX[0].xy, MODEL_MATRIX[1].xy);
	middle = MODEL_MATRIX[3].xy;
	reach = abs(VERTEX);
	world = middle + VERTEX;
	VERTEX = abs(determinant(part)) > 0.0001 ? inverse(part) * VERTEX : vec2(0.0);
}

void fragment() {
	vec2 pixel = floor(world);
	vec2 off = (pixel + 0.5 - middle) / reach;
	float near = max(1.0 - dot(off, off), 0.0);
	ivec2 cell = ivec2(mod(pixel, 4.0));
	COLOR *= floor(near * near * STEPS + (BAYER[cell.y * 4 + cell.x] + 0.5) / 16.0) / STEPS;
}
