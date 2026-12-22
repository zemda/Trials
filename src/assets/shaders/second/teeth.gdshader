shader_type canvas_item;
render_mode skip_vertex_transform;

// a row of teeth that belongs to the view: it hangs around its middle and meets where he is
uniform float open = 1.0;
uniform vec2 meet;
// where the light falls, a tooth goes on glowing for a while after the beam has passed
uniform vec2 lamp;
uniform float heading;
uniform float power = 0.0;
uniform float bare = 0.0;
// the first row is in front of everything
uniform bool is_near = false;

const float LEAD = 0.13;
const float GLOW = 0.8;
// how far the corners of the mouth come in, of the picture's height
const float BEND = 0.24;

varying vec2 world;

void vertex() {
	vec2 middle = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	world.y -= MODEL_MATRIX[3].y * (1.0 - open);
	world += mix(meet, middle, open);
	VERTEX = world;
}

void fragment() {
	float side = UV.x * 2.0 - 1.0;
	vec4 tooth = texture(TEXTURE, vec2(UV.x, max(UV.y - BEND * open * side * side, 0.004)));
	vec2 ray = world - lamp;
	float off = mod(atan(ray.y, ray.x) - heading + PI, TAU) - PI;
	float beam = power * smoothstep(-LEAD, -LEAD * 0.4, off) * (1.0 - smoothstep(LEAD * 0.5, GLOW, off));
	float seen = max(beam, bare);
	COLOR = vec4(tooth.rgb * max(seen, 0.16), tooth.a * (is_near ? 1.0 : seen));
}
