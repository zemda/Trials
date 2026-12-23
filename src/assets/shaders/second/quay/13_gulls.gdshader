shader_type canvas_item;
// gulls that circle up through a tower, their sheet holds the six pictures of a wing beat for each of sixteen headings

uniform float clock = 0.0;
// px from the origin of the swarm to where they are gone
uniform float high = 1180.0;
uniform float climb = 62.0;
uniform float speed = 100.0;
// px from the middle, the innermost and the outermost
uniform vec2 wide = vec2(46.0, 98.0);
uniform float beats = 2.2;

varying flat float light;

void vertex() {
	vec4 luck = INSTANCE_CUSTOM;
	float far = mix(wide.x, wide.y, luck.w);
	float turned = luck.z * TAU - clock * speed / far;
	float up = mod((float(INSTANCE_ID) * 0.618 + luck.x * 0.12) * high + clock * climb * mix(0.85, 1.15, luck.y), high);
	VERTEX += floor(vec2(cos(turned) * far, sin(turned) * far * 0.28 - up));
	light = 1.2 + 0.2 * floor(sin(turned) * 1.9);
	// now and then one glides a little
	float beat = clock * beats + luck.y * 5.0;
	float picture = fract(beat / 6.0) > 0.72 ? 1.0 : floor(fract(beat) * 6.0);
	UV = (UV + vec2(picture, mod(floor(turned / TAU * 16.0 + 0.5), 16.0))) / vec2(6.0, 16.0);
}

void fragment() {
	COLOR = texture(TEXTURE, UV);
	COLOR.rgb *= light;
}
