shader_type canvas_item;
// a vessel along a Line2D on the pixels of the world, lit from the upper left. Texture: r tone, g thickness, one texel a px

uniform float wide = 14.0;
uniform float thick = 3.4;
uniform vec4 dark : source_color = vec4(0.13, 0.045, 0.08, 1.0);
uniform vec4 body : source_color = vec4(0.44, 0.21, 0.27, 1.0);
uniform vec4 shine : source_color = vec4(0.78, 0.55, 0.55, 1.0);
uniform vec4 lamp : source_color = vec4(1.0, 0.74, 0.36, 1.0);
uniform vec4 ember : source_color = vec4(1.0, 0.36, 0.2, 1.0);
uniform float shadow = 0.5;
// px along the line at which the light is, and how long a line that ends where it begins is
uniform float light = -1000.0;
// px along the line at which its answer is
uniform float answer = -1000.0;
uniform float loop = 0.0;
uniform float glow = 0.0;

const vec3 SUN = vec3(-0.46, -0.66, 0.59);
const vec2 DROP = vec2(-1.6, -2.6);
const float STEPS = 9.0;
const float REACH = 11.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 pixel = vec2(dFdx(world.x), dFdy(world.y));
	vec2 ahead = vec2(dFdx(UV.x), dFdy(UV.x)) / pixel;
	vec2 across = vec2(dFdx(UV.y), dFdy(UV.y)) / pixel;
	vec2 off = floor(world) + 0.5 - world;
	vec2 at = UV + vec2(dot(ahead, off), dot(across, off));
	vec3 skin = texture(TEXTURE, at).rgb;
	float radius = thick * (0.8 + 0.4 * skin.g);
	float side = (at.y - 0.5) * wide / radius;
	if (abs(side) > 1.0) {
		float above = (at.y + dot(across, DROP) - 0.5) * wide / radius;
		COLOR = vec4(dark.rgb * 0.25, abs(above) < 1.0 ? shadow : 0.0);
	} else {
		float up = sqrt(1.0 - side * side);
		float sun = max(dot(vec3(normalize(across) * side, up), SUN), 0.0);
		float tone = floor((sun * 0.95 + (skin.r - 0.5) * 0.7) * STEPS + 0.5) / STEPS;
		vec3 tint = mix(dark.rgb, body.rgb, smoothstep(0.0, 0.62, tone));
		tint = mix(tint, shine.rgb, smoothstep(0.62, 1.05, tone));
		vec2 away = abs(at.x * wide * TEXTURE_PIXEL_SIZE.y / TEXTURE_PIXEL_SIZE.x - vec2(light, answer));
		away = loop > 0.0 ? min(away, abs(loop - away)) : away;
		vec2 shines = exp(-away / REACH);
		float lit = 0.35 + 0.75 * up;
		float takes = 0.35 + 0.65 * skin.r;
		tint = mix(tint, ember.rgb * lit, shines.y * takes);
		COLOR = vec4(mix(tint, lamp.rgb * lit, max(shines.x, glow) * takes), 1.0);
	}
}
