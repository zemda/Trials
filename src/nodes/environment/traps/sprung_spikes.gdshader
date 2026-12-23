shader_type canvas_item;

uniform vec4 region;
uniform int teeth = 1;
uniform vec4 sunk;
uniform vec4 shift;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 size = vec2(textureSize(TEXTURE, 0));
	vec2 at = floor(UV * size) - region.xy;
	float wide = region.z / float(teeth);
	int tooth = clamp(int(at.x / wide), 0, teeth - 1);
	vec2 from = at - vec2(shift[tooth], sunk[tooth]);
	if (from.y > region.w - 1.0) {
		from.y = at.y;
	}
	if (from.y < 0.0 || from.x < float(tooth) * wide || from.x >= float(tooth + 1) * wide) {
		discard;
	}
	COLOR = texture(TEXTURE, (region.xy + from + 0.5) / size) * tint;
}
