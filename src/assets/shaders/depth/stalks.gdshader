shader_type canvas_item;

// how far the tips lean to the right, over the height
instance uniform float lean = 0.0;
// plants are drawn light, their colour counts twice, that of things once
uniform bool plant = true;

// steeper and the blades would break into dots
const float MOST = 0.5;
const float TREMBLE = 0.03;

varying vec4 tint;

void vertex() {
	tint = COLOR;
	// tips lean out of the picture
	float side = sign(UV.x - 0.5);
	float room = ceil(min(abs(lean) + TREMBLE, MOST) / TEXTURE_PIXEL_SIZE.y);
	VERTEX.x += side * room;
	UV.x += side * room * TEXTURE_PIXEL_SIZE.x;
}

void fragment() {
	vec2 size = vec2(textureSize(TEXTURE, 0));
	vec2 texel = floor(UV * size);
	float up = 1.0 - texel.y / size.y;
	float shift = floor(clamp(lean + TREMBLE * sin(TIME * 3.1 + up * 4.0), -MOST, MOST) * up * up * size.y + 0.5);
	float x = texel.x - shift;
	vec4 blade = x < 0.0 || x >= size.x ? vec4(0.0) : texelFetch(TEXTURE, ivec2(vec2(x, texel.y)), 0);
	COLOR = tint * blade * (plant ? blade : vec4(1.0));
}
