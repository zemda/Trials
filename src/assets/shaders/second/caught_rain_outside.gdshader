shader_type canvas_item;
// caught_rain.gdshader for a level with rooms: no drop falls below the uppermost ground of its column

uniform float clock = 0.0;
uniform vec2 fall = vec2(110.0, 620.0);
uniform float unlike = 0.3;
uniform vec2 box = vec2(900.0, 560.0);
uniform vec4 tone : source_color = vec4(0.53, 0.66, 0.56, 0.6);
// world y of that ground, one texel for each column of tiles
uniform sampler2D roofs : filter_nearest, repeat_disable;
uniform float first_column = 0.0;

varying float along;

void vertex() {
	vec2 from = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	vec2 middle = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	vec2 at = from + fall * clock * (1.0 + unlike * (INSTANCE_CUSTOM.x - 0.5));
	at = middle + mod(at - middle + box * 0.5, box) - box * 0.5;
	int column = clamp(int(floor(at.x / 16.0) - first_column), 0, textureSize(roofs, 0).x - 1);
	along = UV.y;
	VERTEX.x += VERTEX.y * fall.x / fall.y;
	VERTEX = at.y < texelFetch(roofs, ivec2(column, 0), 0).r ? VERTEX + floor(at) - from : vec2(0.0);
}

void fragment() {
	COLOR = vec4(tone.rgb * (0.55 + 0.45 * step(0.4, along)), tone.a);
}
