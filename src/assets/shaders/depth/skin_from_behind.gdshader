shader_type canvas_item;
render_mode unshaded, blend_disabled;

// both drawings hold names of tones, see Sheet
uniform sampler2D thin : filter_nearest, repeat_disable, hint_default_black;
uniform vec4 tones[64];
uniform vec4 thin_tones[64];
uniform sampler2D heat : filter_linear, repeat_disable;
// what shines through all the time, see LightBehind
uniform float standing = 0.2;
uniform vec2 lamp;
uniform float power = 0.6;
uniform float reach = 200.0;
uniform float disc = 0.0;
uniform float disc_power = 0.0;
uniform float left : hint_range(0.0, 1.0) = 1.0;
// texel the beat comes from
uniform vec2 from;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float speed = 2400.0;
// s since the beat
uniform float age = 9.0;

const float RISE = 0.08;
const float HOLD = 0.3;
const float GONE = 0.62;
const float GLIMMER = 2.4;
const float SOFT = 10.0;
const float BREATH = 5.0;
const float DIM = 0.5;

void fragment() {
	// beyond its edge a sheet goes on as in a mirror, without the light cut of the edge itself
	vec2 rim = 2.5 * TEXTURE_PIXEL_SIZE;
	vec2 at = clamp(1.0 - abs(1.0 - mod(UV, 2.0)), rim, 1.0 - rim);
	vec4 own = tones[int(texture(TEXTURE, at).r * 255.0 + 0.5)];
	if (own.a < 0.5) {
		discard;
	}
	float through = thin_tones[int(texture(thin, at).r * 255.0 + 0.5)].r;
	vec2 texel = UV / TEXTURE_PIXEL_SIZE;
	float off = distance(texel, lamp);
	float glow = power / (1.0 + off * off / (reach * reach)) + disc_power * smoothstep(disc + SOFT, disc - SOFT, off);
	float steady = (standing + left * glow) * (0.95 + 0.05 * sin((TIME / BREATH - off / 1400.0) * TAU));
	float far = distance(texel, from);
	float late = age - far / speed;
	float beat = smoothstep(0.0, RISE, late) * max(1.0 - smoothstep(HOLD, GONE, late), 0.2 * (1.0 - smoothstep(GONE, GLIMMER, late)));
	beat *= strength * mix(1.0, 0.7, smoothstep(0.0, 900.0, far));
	float light = through * (steady + max(1.0 - steady, 0.0) * beat);
	COLOR = vec4(own.rgb * (1.0 - DIM * min(light, 1.0)) + texture(heat, vec2(light, 0.5)).rgb, 1.0);
}
