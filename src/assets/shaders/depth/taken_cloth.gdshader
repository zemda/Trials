shader_type canvas_item;

#include "res://assets/shaders/depth/over_vat.gdshaderinc"

// where every point of the cloth is, one picture below the other, blue is how it faces the light
uniform sampler2D motion : filter_nearest;
uniform ivec2 points = ivec2(13, 40);
uniform float per_second = 30.0;
// the part of the drawing that is cloth
uniform vec4 body = vec4(0.0, 0.0, 1.0, 1.0);
uniform float sway = 2.5;
instance uniform float clock = 0.0;

varying vec2 texel;
varying float faces;

void vertex() {
	ivec2 cell = ivec2(round(UV * vec2(points - 1)));
	float at = clamp(clock * per_second, 0.0, float(textureSize(motion, 0).y / points.y - 1) - 0.01);
	vec3 place = mix(texelFetch(motion, cell + ivec2(0, int(at) * points.y), 0).xyz, texelFetch(motion, cell + ivec2(0, (int(at) + 1) * points.y), 0).xyz, fract(at));
	place.x += sway * (1.0 - smoothstep(0.0, 0.8, clock)) * UV.y * sqrt(UV.y) * sin(TIME * 0.8 - UV.y * 1.1);
	VERTEX = place.xy;
	faces = place.z;
	UV = body.xy + UV * body.zw;
	texel = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 paint = textureLod(TEXTURE, UV, 0.0);
	if (paint.a < 0.5) {
		discard;
	}
	COLOR = vec4(over_vat(vec4(paint.rgb * faces, paint.a), floor(texel) + 0.5, 1.0), 1.0);
}
