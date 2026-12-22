shader_type canvas_item;
render_mode unshaded, blend_disabled;

// a sheet of named tones, those half see-through are vessels that glimmer on a beat
uniform vec4 tones[64] : source_color;
uniform sampler2D heat : filter_linear, repeat_disable, hint_default_black;
// texel the light comes from
uniform vec2 deep;
uniform float speed = 900.0;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
// texel the flesh is drawn to on a beat, how far that is felt
uniform vec2 core;
uniform float reach = 600.0;
uniform float squeeze : hint_range(0.0, 0.2) = 0.0;
// s since the beat
uniform float age = 9.0;

const float RISE = 0.05;
const float HOLD = 0.16;
const float GONE = 0.7;
const float GLIMMER = 2.4;
const float WAVE = 2600.0;

float drawn_in(float late) {
	return smoothstep(0.0, 0.07, late) * exp(-5.5 * max(late - 0.07, 0.0)) * cos(9.0 * max(late - 0.07, 0.0));
}

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 at = floor(UV * size) + 0.5;
	vec2 arm = at - core;
	float away = length(arm);
	float pull = squeeze * drawn_in(age - away / WAVE) * exp(-away * away / (reach * reach));
	// the next drawing goes on where this one ends
	vec2 from = clamp(at + arm * pull + vec2(-arm.y, arm.x) * pull * 0.6, vec2(0.5), size - 0.5);
	vec4 own = tones[int(texelFetch(TEXTURE, ivec2(from), 0).r * 255.0 + 0.5)];
	if (own.a < 0.5) {
		discard;
	}
	float late = age - distance(at, deep) / speed;
	float beat = smoothstep(0.0, RISE, late) * max(1.0 - smoothstep(HOLD, GONE, late), 0.22 * (1.0 - smoothstep(GONE, GLIMMER, late)));
	float vessel = step(own.a, 0.9) * (0.45 + 2.2 * own.r);
	COLOR = vec4(own.rgb + texture(heat, vec2(vessel * beat * strength, 0.5)).rgb, 1.0);
}
