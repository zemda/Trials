shader_type canvas_item;
// chips and dust of the stones that hit the floor one after the other, `every` seconds, the first one at `first`

uniform float clock = 0.0;
uniform float first = 0.8;
uniform float every = 3.6;
uniform float lasts = 1.0;
uniform float gravity = 620.0;
uniform vec4 dark : source_color = vec4(0.10, 0.16, 0.13, 1.0);
uniform vec4 pale : source_color = vec4(0.62, 0.74, 0.65, 1.0);

varying flat float light;

void vertex() {
	float age = clock - first;
	age = age < 0.0 ? -1.0 : mod(age, every);
	vec4 luck = INSTANCE_CUSTOM;
	float big = floor(1.0 + 3.6 * luck.z * luck.z * luck.z);
	vec2 thrown = vec2((luck.x - 0.5) * 340.0, -60.0 - 250.0 * luck.y * luck.y);
	vec2 to = thrown * age + vec2(0.0, 0.5 * gravity * age * age);
	bool gone = age < 0.0 || age > lasts * (0.5 + 0.5 * luck.w) || to.y > 3.0;
	light = luck.w;
	VERTEX = gone ? vec2(0.0) : floor(VERTEX * big + to);
}

void fragment() {
	COLOR = mix(dark, pale, floor(light * 4.0) / 3.0);
}
