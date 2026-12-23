shader_type canvas_item;
render_mode unshaded;

uniform sampler2D house : filter_nearest, repeat_disable, hint_default_black;
uniform vec2 base;
uniform sampler2D shapes : filter_nearest, repeat_disable, hint_default_transparent;
uniform vec2 shapes_base;
uniform vec2 view_center;
uniform vec4 floors[4];
uniform float most = 0.5;
uniform float reach = 72.0;
uniform float soft = 56.0;
varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	COLOR = vec4(0.0);
	for (int i = 0; i < 4; i++) {
		vec4 each = floors[i];
		float down = world.y - each.y;
		if (world.x > each.x && world.x < each.z && down > 0.0 && down < each.w) {
			vec3 color = texelFetch(house, ivec2(floor(world) - base), 0).rgb;
			vec4 there = texelFetch(shapes, ivec2(floor(vec2(world.x, each.y - down)) - shapes_base), 0);
			float strength = most * smoothstep(reach, 0.0, down) * step(2.0, down);
			COLOR.rgb = color * (1.0 - there.a * strength) + there.rgb * strength;
			COLOR.a = smoothstep(each.w, each.w * 0.5, down) * smoothstep(4.0, 40.0, each.y - view_center.y) * smoothstep(0.0, soft, min(world.x - each.x, each.z - world.x));
			break;
		}
	}
}
