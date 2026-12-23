shader_type canvas_item;
render_mode unshaded, blend_disabled;

// the drawing holds names of tones, see Sheet
uniform vec4 tones[64] : source_color;
uniform bool named = false;
// s the world has gone on
uniform float clock = 0.0;
// texel the lamp turns at, and how far its light reaches
uniform vec2 lamp = vec2(0.0);
uniform float reach = 300.0;
// radians a second and where it looks at the start
uniform float turns = 1.1;
uniform float turned = 0.25;
uniform float strong = 1.35;
uniform vec3 amber : source_color = vec3(1.0, 0.84, 0.60);

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	if (named) {
		own = tones[int(own.r * 255.0 + 0.5)];
	}
	if (own.a < 0.3) {
		discard;
	}
	vec2 off = UV / TEXTURE_PIXEL_SIZE - lamp;
	float away = length(off);
	float beam = pow(abs(cos(atan(off.y, off.x) - clock * turns - turned)), 9.0) * exp(-away / reach) * smoothstep(8.0, 40.0, away);
	COLOR = vec4(own.rgb * (1.0 + strong * beam * amber), 1.0);
}
