shader_type canvas_item;
render_mode unshaded;

// px a second the light comes down
const float FALLS = 900.0;

// of its picture red says how bright, green when its string comes, blue what is string
uniform vec3 dim : source_color = vec3(0.02, 0.035, 0.035);
uniform vec3 glow : source_color = vec3(0.5, 0.56, 0.47);
uniform float sways = 1.0;
// px it goes up when they are drawn
uniform float lifts = 10.0;
// s since the first of them
instance uniform float clock = -1.0;
instance uniform float pull : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 at = UV * size + vec2(0.0, pull * lifts);
	at.x += sways * sin(clock * 0.9 + at.x * 0.007) * at.y / size.y;
	vec4 told = at.y < size.y ? textureLod(TEXTURE, at / size, 0.0) : vec4(0.0);
	if (told.a == 0.0) {
		discard;
	}
	float since = clock - told.g * 2.55 - at.y / FALLS;
	float light = told.r * told.r * (1.0 + 1.1 * exp(-5.0 * max(since, 0.0)));
	float runs = fract(told.g * 37.0 + clock * 0.21) * 3.0;
	float near = (at.y / size.y - runs) * 7.0;
	light *= 1.0 + told.b * (1.3 * exp(-near * near) + 0.7 * pull);
	COLOR = vec4(mix(dim, glow, light), told.a * clamp(since * 10.0, 0.0, 1.0));
}
