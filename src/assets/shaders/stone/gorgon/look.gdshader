shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// Her look: the light of her masks, only stronger. It fans out of her eyes over the whole hall and a shaft of it falls straight on each spot.
// WorldPixels paints it, each pixel is one of the world. It covers nothing, so its alpha is 0.
#include "res://assets/shaders/stone/gold_look.gdshaderinc"

uniform vec4 light : source_color = vec4(0.96, 0.74, 0.26, 0.34);
uniform float shaft = 1.1;
// everywhere, and from there to the eye that is nearer to him
uniform vec2 her;
uniform vec2 other = vec2(-150.0, 0.0);
// middle and half the width of each spot, 0 is none
uniform vec3 spots[3];

varying vec2 world;
varying vec4 tone;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	tone = COLOR;
}

void fragment() {
	vec2 way = world - her - other;
	float near = exp(-length(way) / reach.x);
	float core = near * near * near;
	float rays = ray(way.y / (abs(way.x) + abs(way.y)) * 260.0);
	float shine = mix(reach.y, 1.0, near) * (0.35 + 0.9 * rays) + 0.6 * core + 0.5 * mote(world);
	way = world - her;
	for (int i = 0; i < 3; i++) {
		vec2 to = spots[i].xy - her;
		float down = way.y / to.y;
		if (spots[i].z > 0.0 && down > 0.0 && down < 1.0) {
			float across = (way.x - to.x * down) / max(spots[i].z * down, 1.0);
			shine += shaft * max(1.0 - across * across, 0.0) * mix(1.1, 0.7, down) * (0.4 + 0.8 * rays);
		}
	}
	// none of it lies before her own face
	shine *= smoothstep(other.x + 48.0, other.x - 40.0, way.x);
	COLOR = vec4(gold(light.rgb, near + core) * tone.rgb * tone.a * min(light.a * shine, 1.0), 0.0);
}
