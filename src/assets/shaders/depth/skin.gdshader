shader_type canvas_item;

#include "res://assets/shaders/upright.gdshaderinc"

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

uniform sampler2D fill : filter_nearest, repeat_enable;
uniform sampler2D edge_mask : filter_linear;
uniform vec2 grid_origin;
uniform float cell_size = 16.0;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 deep : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 outline : source_color = vec4(1.0);
uniform float levels = 3.0;
uniform float core = 0.0;
uniform sampler2D foot : filter_nearest, repeat_enable;
uniform float foot_top = 1.0e6;
// how far a loose piece is from its place
uniform vec2 gone = vec2(0.0);
// y of the surface it can sink under
uniform float water = 1.0e6;
// how much redder than blue lamplight is
uniform float glow = 1.0;

varying vec2 world;

void vertex() {
	world = upright((MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy - gone);
}

void fragment() {
	float ink = max(COLOR.r, max(COLOR.g, COLOR.b));
	vec2 pixel = floor(world);
	ivec2 cell = ivec2(mod(pixel, 4.0));
	float threshold = (BAYER[cell.y * 4 + cell.x] + 0.5) / 16.0;
	vec2 mask_uv = (world - grid_origin) / cell_size / vec2(textureSize(edge_mask, 0));
	float near = clamp(floor(texture(edge_mask, mask_uv).r * levels + threshold) / levels, core, 1.0);
	vec3 rock = texture(fill, (pixel + 0.5) / vec2(textureSize(fill, 0))).rgb * tint.rgb;
	float under = pixel.y + 0.5 - foot_top;
	if (under > 0.0) {
		vec2 size = vec2(textureSize(foot, 0));
		vec4 mud = texture(foot, vec2((pixel.x + 0.5) / size.x, min(under, size.y - 0.5) / size.y));
		rock = mix(rock, mud.rgb, mud.a);
	}
	near = max(near, smoothstep(glow, glow * 2.0, rock.r - rock.b));
	COLOR.rgb = ink > 0.5 ? outline.rgb * ink : mix(deep.rgb, rock, near);
	COLOR.a *= step(world.y + gone.y, water);
}
