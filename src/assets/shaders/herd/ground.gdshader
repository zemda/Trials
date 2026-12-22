shader_type canvas_item;
// black ground cut open, its white edge stays

uniform sampler2D art : source_color, filter_nearest, repeat_disable;
// left top of the picture in the world
uniform vec2 corner = vec2(0.0);
// px below the corner where it goes under water, its edge ends there
uniform float water = 236.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 tile = texture(TEXTURE, UV);
	vec3 mud = texture(art, (world - corner) / vec2(textureSize(art, 0))).rgb;
	float edge = smoothstep(0.15, 0.5, max(tile.r, max(tile.g, tile.b))) * smoothstep(water, water - 40.0, world.y - corner.y);
	COLOR = vec4(mix(mud, tile.rgb, edge), tile.a);
}
