shader_type canvas_item;

#include "res://assets/shaders/herd/fog.gdshaderinc"

// rg which way it faces, b how wet it is
uniform sampler2D shape : filter_nearest, repeat_disable;
// toward the light, z toward the eye
uniform vec3 moon = vec3(-0.56, -0.62, 0.55);
uniform vec3 moonlight = vec3(0.92, 1.06, 1.06);
uniform vec3 shade = vec3(0.085, 0.125, 0.135);
// world y the fog lies on
uniform float waterline = 100000.0;

// px from joint to joint. A bone turned toward us gets short, its round ends stay round
instance uniform float bone = 0.0;
// px the end of what hangs swings
instance uniform float limp = 0.0;

const float CAP = 7.0;
const float STEPS = 15.0;
const float FOG_UP = 150.0;
const float DIPS = 22.0;

varying float along;
varying flat float seen;
varying flat float root;
varying flat vec2 axis_x;
varying flat vec2 axis_y;

void vertex() {
	seen = length(MODEL_MATRIX[1].xy);
	axis_x = normalize(MODEL_MATRIX[0].xy);
	axis_y = MODEL_MATRIX[1].xy / seen;
	along = -VERTEX.y * seen;
	if (bone > 0.0) {
		bool tip = VERTEX.y < -bone * 0.5;
		root = UV.y + (tip ? bone + CAP : -CAP) * TEXTURE_PIXEL_SIZE.y;
		along = tip ? bone * seen + CAP : -CAP;
		VERTEX.y = -along / seen;
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	view_center = center_of_view(SCREEN_MATRIX, CANVAS_MATRIX);
}

void fragment() {
	vec2 uv = UV;
	if (bone > 0.0) {
		float shaft = bone * seen;
		float at = along < 0.0 ? along : (along > shaft ? along - shaft + bone : along / seen);
		uv.y = root - at * TEXTURE_PIXEL_SIZE.y;
	}
	if (limp > 0.0) {
		float down = max(-along, 0.0) / 60.0;
		uv.x += sin(TIME * 1.6 - down * 3.0 + axis_y.x * 4.0 + limp) * limp * down * down * TEXTURE_PIXEL_SIZE.x;
	}
	vec4 paint = texture(TEXTURE, uv);
	if (paint.a < 0.5) {
		discard;
	}
	vec3 form = texture(shape, uv).rgb;
	vec2 slant = form.rg * 2.0 - 1.0;
	vec3 normal = vec3(axis_x * slant.x + axis_y * slant.y, sqrt(max(1.0 - dot(slant, slant), 0.0)));
	vec3 toward = normalize(moon);
	float dots = grain(uv / TEXTURE_PIXEL_SIZE);
	float lit = max(dot(normal, toward), 0.0) * 0.92;
	float rim = pow(1.0 - normal.z, 1.5) * max(dot(normal.xy, normalize(moon.xy)), 0.0) * 0.55;
	float tone = floor((lit + rim) * STEPS + dots) / STEPS;
	// water still runs down on it
	float run = texture(fog_noise, vec2(world.x * 0.043, world.y * 0.011 - TIME * 0.21)).r;
	float glint = pow(max(dot(normal, normalize(toward + vec3(0.0, 0.0, 1.0))), 0.0), 26.0) + smoothstep(0.6, 0.72, run) * tone * 0.45;
	vec3 color = paint.rgb * (shade + moonlight * tone) + glint * form.b * vec3(0.42, 0.5, 0.5);
	float low = smoothstep(FOG_UP, 0.0, waterline - world.y);
	float noise = shreds(world, TIME);
	float veil = floor(clamp(low * (0.5 + noise * 0.4), 0.0, 1.0) * 30.0 + grain(world)) / 30.0;
	// no edge where it stands in the water
	float dips = smoothstep(0.0, DIPS, waterline - world.y + noise * 5.0 - dots * 3.0);
	COLOR = vec4(mix(color, fog_at(view_center.y - world.y, noise * 14.0), veil), COLOR.a * dips);
}
