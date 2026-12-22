shader_type canvas_item;

// fire seen through cracks: the red of the picture says how hot a place is, a sheet of flames runs up behind it
uniform float clock = 0.0;
uniform sampler2D flames : filter_nearest, repeat_enable;
uniform float rise = 46.0;
uniform vec4 ramp[6] : source_color;

varying vec2 texel;

void vertex() {
	texel = VERTEX;
}

void fragment() {
	vec4 place = texture(TEXTURE, UV);
	if (place.a < 0.5) {
		discard;
	}
	vec2 size = vec2(textureSize(flames, 0));
	float flame = texture(flames, (floor(texel) + vec2(0.5, 0.5 + floor(clock * rise))) / size).r;
	COLOR = vec4(ramp[clamp(int(floor(place.r * (1.1 + 5.4 * flame) + 0.35)), 0, 5)].rgb, 1.0);
}
