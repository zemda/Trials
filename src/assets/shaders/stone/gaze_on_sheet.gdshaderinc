// his eyes on the sheet, and where he looks: from -1 to 1 while he turns
uniform vec2 eyes;
uniform float side = 1.0;
// what is left of the picture behind his back
uniform vec3 shade : source_color = vec3(0.3, 0.36, 0.5);

// the same edge as in gaze_light
const float SOFT = 46.0;
const float LEAN = 0.24;

float looked_at(vec2 p) {
	vec2 away = p - eyes;
	return smoothstep(-SOFT, SOFT, away.x * side - abs(away.y) * LEAN * abs(side) + SOFT * 0.5);
}
