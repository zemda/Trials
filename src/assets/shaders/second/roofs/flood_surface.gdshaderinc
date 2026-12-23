#include "res://assets/shaders/parts/noise.gdshaderinc"
#include "res://assets/shaders/parts/bayer.gdshaderinc"

// how far the flood lies below its level, for a place that is carried along with it
float swell(float run, float clock) {
	return 13.0 * (noise(vec2(run * 0.016, 2.0)) - 0.5) + 6.0 * (noise(vec2(run * 0.07 - clock * 0.5, 5.0)) - 0.5);
}
