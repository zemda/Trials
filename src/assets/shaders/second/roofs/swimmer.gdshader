shader_type canvas_item;
// a body that lies straight in its picture, bent like one that swims, seen through water

uniform float clock;
// seconds from one beat of the tail to the next
uniform float beat = .77;
uniform float tail = 13.0;
uniform float head = 1.6;
uniform float waves = 1.15;
uniform vec3 water : source_color = vec3(.047, .15, .10);
uniform float clear : hint_range(0., 1.) = .52;

void fragment() {
	vec2 size = 1. / TEXTURE_PIXEL_SIZE;
	vec2 at = floor(UV * size) + .5;
	float along = at.x / size.x;
	float bend = mix(tail, head, smoothstep(0., .85, along)) * sin(PI * clock / beat + along * waves * TAU);
	at.y += floor(bend + .5);
	vec4 paint = texture(TEXTURE, at / size) * step(0., at.y) * step(at.y, size.y);
	// what lies deeper takes more of the water
	float deep = smoothstep(.2, 1., at.y / size.y);
	COLOR = vec4(mix(paint.rgb, water, 0.34 + .42 * deep), paint.a * clear);
}
