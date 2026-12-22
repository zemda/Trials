shader_type canvas_item;

// what a vent blows: fire over all that scalds, above it a breath that gets thin and narrow
// the picture says how it looks: from thin to dense across, its lower half from the grate to where the scalding ends, its upper half from there to the top

uniform sampler2D noise : repeat_enable, filter_linear;
// px of a streak and px it rises in a second
uniform vec2 streak = vec2(7.0, 24.0);
uniform float speed = 190.0;
// px the fire licks over the line, no spot below it is ever without fire
uniform float lick = 13.0;
uniform float narrowest = 0.45;
// px
instance uniform vec2 extent = vec2(32.0, 128.0);
instance uniform float scald = 32.0;
instance uniform float heat = 1.0;

varying vec2 place;

void vertex() {
	place = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 at = floor(UV * extent) + 0.5;
	float up = (extent.y - at.y) / max(heat, 0.05);
	float side = abs(at.x / extent.x * 2.0 - 1.0);
	at += place + vec2(2.0 * sin(up * 0.07 - TIME * 7.0), TIME * speed);
	vec2 wave = at / (streak * 8.0);
	float slow = texture(noise, wave).r;
	float fast = texture(noise, wave * vec2(-1.7, 1.45)).r;
	float dense = smoothstep(0.3, 0.7, mix(slow, fast, 0.4));
	up = max(up - lick * smoothstep(0.15, 0.8, mix(fast, slow, 0.35)) * (1.0 - 0.75 * side * side), 0.0);
	float over = clamp((up - scald) / max(extent.y - scald, 1.0), 0.0, 1.0);
	float wide = mix(1.0, narrowest, over);
	dense -= smoothstep(0.55 * wide, wide, side) * (over > 0.0 ? 1.0 : 0.6);
	COLOR = texture(TEXTURE, clamp(vec2(dense, up < scald ? 1.0 - 0.5 * up / scald : 0.5 - 0.5 * over), 0.001, 0.999));
}
