shader_type canvas_item;
// slates that come loose on a roof, slide down it, fly off its edge and fall

uniform float clock = 0.0;
// then they come again, a whole part of what drives the clock
uniform float period = 2.88;
// from the ridge: one px down the roof, where they come loose and where the roof ends
uniform vec2 down = vec2(0.718, 0.696);
uniform vec2 loose = vec2(30.0, 120.0);
uniform float edge = 136.5;
uniform float pull = 95.0;
uniform float gravity = 240.0;
uniform float ground = 325.0;
uniform float kinds = 3.0;
uniform vec4 dark : source_color = vec4(0.04, 0.1, 0.07, 1.0);
uniform vec4 pale : source_color = vec4(0.23, 0.45, 0.31, 1.0);

varying float side;

void vertex() {
	vec4 luck = INSTANCE_CUSTOM;
	float t = mod(clock + luck.x * period, period);
	float from = mix(loose.x, loose.y, luck.y);
	float leaves = sqrt(2.0 * (edge - from) / pull);
	float slides = min(t, leaves);
	float falls = max(t - leaves, 0.0);
	vec2 at = down * (from + 0.5 * pull * slides * slides + pull * leaves * falls) + vec2(0.0, 0.5 * gravity * falls * falls);
	float turn = atan(down.y, down.x) + falls * (luck.z - 0.3) * 11.0;
	side = cos(falls * (4.0 + 5.0 * luck.w));
	float seen = min(t * 9.0, 1.0) * step(at.y, ground);
	vec2 corner = VERTEX * vec2(1.0, 0.25 + 0.75 * abs(side)) * seen;
	VERTEX = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * corner + floor(at + vec2(down.y, -down.x) * 1.5);
	UV.y = (UV.y + floor(luck.w * kinds * 0.999)) / kinds;
}

void fragment() {
	vec4 slate = texture(TEXTURE, UV);
	if (slate.a < 0.5) {
		discard;
	}
	COLOR = vec4(mix(dark.rgb, pale.rgb, floor(slate.r * (0.8 + 0.3 * side) * 4.0) / 4.0), 1.0);
}
