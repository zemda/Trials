// the light of a lamp that falls out through a row of windows, all places as they are seen on the play plane
uniform vec2 lamp = vec2(0.0);
// both ends of the row
uniform vec4 sill = vec4(0.0);
uniform float panes = 4.0;
// what is open of each
uniform vec2 pane = vec2(0.2, 0.8);
uniform float shine = 0.0;
uniform vec3 window_color : source_color = vec3(1.0, 0.62, 0.28);
// px behind the play plane from which things stand in it
uniform float lit_from = 170.0;
const float LIT = 4.6;

float window_light(vec2 at) {
	vec2 row = sill.zw - sill.xy;
	vec2 start = sill.xy - lamp;
	vec2 ray = at - lamp;
	float across = ray.x * row.y - ray.y * row.x;
	// share of the way at which the ray passes the windows, and which one it takes
	float passed = (start.x * row.y - start.y * row.x) / across;
	float along = (start.x * ray.y - start.y * ray.x) / across;
	if (passed <= 0.0 || passed >= 1.0 || along <= 0.0 || along >= 1.0) {
		return 0.0;
	}
	float place = fract(along * panes);
	float soft = 0.035 + 0.13 * (1.0 - passed);
	float open = smoothstep(pane.x - soft, pane.x + soft, place) * smoothstep(pane.y + soft, pane.y - soft, place);
	float bar = 1.0 - 0.55 * passed * smoothstep(0.075, 0.03, abs(place - 0.5));
	return open * bar * passed;
}
