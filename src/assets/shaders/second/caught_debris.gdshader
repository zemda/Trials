shader_type canvas_item;
// planks of a ship that has just burst: thrown out, falling, then lying where they fell

uniform float clock = 0.0;
// seconds from one burst to the next, 0 for a single one
uniform float every = 0.0;
uniform float gravity = 120.0;
// where they come down, from the origin of the swarm
uniform float ground = 60.0;
// px per second, slowest and fastest, how wide the fan is and where its middle points, 0 is up
uniform vec2 thrown = vec2(60.0, 250.0);
uniform float fan = 2.5;
uniform float aim = 0.0;
uniform float kinds = 4.0;
uniform vec3 dark : source_color = vec3(0.03, 0.07, 0.05);
uniform vec3 pale : source_color = vec3(0.2, 0.42, 0.29);
uniform vec3 ember : source_color = vec3(1.0, 0.5, 0.16);

varying float heat;
varying float side;

void vertex() {
	vec4 luck = INSTANCE_CUSTOM;
	float way = aim + (luck.x - 0.5) * fan;
	vec2 speed = vec2(sin(way), -cos(way)) * mix(thrown.x, thrown.y, luck.y * luck.y);
	float drop = ground + 10.0 * luck.w;
	float lands = (-speed.y + sqrt(speed.y * speed.y + 2.0 * gravity * drop)) / gravity;
	float since = every > 0.0 ? mod(clock, every) : clock;
	float t = min(since, lands);
	bool lies = since >= lands;
	float turn = lies ? (luck.z - 0.5) * 0.5 : luck.z * 6.28 + t * (luck.w - 0.5) * 9.0;
	float roll = lies ? 0.5 : cos(luck.x * 40.0 + t * (3.0 + 5.0 * luck.z));
	vec2 corner = VERTEX * vec2(0.6 + 0.7 * luck.w, abs(roll) * 0.8 + 0.2);
	VERTEX = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * corner + floor(speed * t + vec2(0.0, 0.5 * gravity * t * t));
	heat = exp(-t * (0.55 + luck.y)) * step(0.35, luck.z);
	side = roll;
	UV.y = (UV.y + floor(luck.w * kinds * 0.999)) / kinds;
}

void fragment() {
	vec4 wood = texture(TEXTURE, UV);
	if (wood.a < 0.5) {
		discard;
	}
	float lit = floor(wood.r * (0.75 + 0.35 * side) * 5.0) / 5.0;
	COLOR = vec4(mix(mix(dark, pale, lit), ember * (0.45 + lit), floor(heat * wood.g * 4.0) / 4.0), 1.0);
}
