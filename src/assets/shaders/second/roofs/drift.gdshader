shader_type canvas_item;
// what the flood carries: every one stays at its place in the water and goes where that goes

#include "res://assets/shaders/second/roofs/flood_surface.gdshaderinc"

uniform float clock = 0.0;
uniform float runs = 70.0;
// from where to where, px
uniform vec2 reach = vec2(-440.0, 5480.0);
uniform float kinds = 8.0;

void vertex() {
	vec4 luck = INSTANCE_CUSTOM;
	float far = reach.y - reach.x;
	float x = reach.x + mod(luck.x * far + clock * runs, far);
	float run = x - clock * runs;
	float turn = (swell(run + 8.0, clock) - swell(run - 8.0, clock)) / 16.0 + 0.16 * sin(clock * 1.9 + luck.y * 6.28) + (luck.z - 0.5) * 0.5;
	VERTEX = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX + vec2(x, swell(run, clock));
	UV.x = (UV.x + floor(luck.w * kinds)) / kinds;
}
