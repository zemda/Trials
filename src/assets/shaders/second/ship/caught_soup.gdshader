shader_type canvas_item;
// soup that leaves its pot in beads, one after the other, until they burst on the deck

uniform float clock = 0.0;
uniform float gravity = 300.0;
// px from the pot down to the deck
uniform float ground = 100.0;
// px per second, slowest and fastest
uniform vec2 thrown = vec2(40.0, 150.0);
// where they fly, 0 is up, and how wide
uniform float aim = -0.9;
uniform float fan = 0.9;
// seconds from one splash of the pot to the next
uniform float every = 2.2;
uniform vec4 pale : source_color = vec4(1.0, 0.84, 0.46, 1.0);
uniform vec4 deep : source_color = vec4(0.74, 0.43, 0.15, 1.0);

varying flat vec2 size;

void vertex() {
	vec4 luck = INSTANCE_CUSTOM;
	float t = mod(clock + luck.x * 0.75 * every, every);
	float way = aim + (luck.y - 0.5) * fan;
	vec2 speed = vec2(sin(way), -cos(way)) * mix(thrown.x, thrown.y, luck.z);
	float lands = (-speed.y + sqrt(speed.y * speed.y + 2.0 * gravity * ground)) / gravity;
	bool flies = t < lands;
	float r = flies ? floor(2.4 + 3.4 * luck.w * luck.w) : max(0.0, 5.0 - 22.0 * (t - lands));
	size = flies ? vec2(r) : vec2(r + 1.0, 1.0);
	t = min(t, lands);
	VERTEX = VERTEX * size * (r > 0.5 ? 1.0 : 0.0) + floor(speed * t + vec2(0.0, 0.5 * gravity * t * t));
}

void fragment() {
	vec2 at = floor(UV * size);
	bool corner = size.x > 3.5 && size.y > 3.5 && (at.x == 0.0 || at.x == size.x - 1.0) && (at.y == 0.0 || at.y == size.y - 1.0);
	COLOR = corner ? vec4(0.0) : (at.x + at.y < 1.5 ? pale : (at.x + at.y > size.x + size.y - 4.5 ? deep : mix(deep, pale, 0.55)));
}
