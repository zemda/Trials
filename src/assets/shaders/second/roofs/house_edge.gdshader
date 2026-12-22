shader_type canvas_item;
// only the light line of a wall, what the wall is made of is painted behind it

uniform vec3 edge : source_color = vec3(0.886, 0.933, 0.886);

void fragment() {
	vec4 tile = texture(TEXTURE, UV);
	COLOR = vec4(edge, tile.a * step(0.5, tile.r));
}
