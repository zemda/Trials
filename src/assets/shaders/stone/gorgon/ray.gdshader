shader_type canvas_item;
render_mode unshaded, blend_add;

// Her look thrown back by his shield. It shoots along its line, stands there and frays out.

uniform sampler2D marble : repeat_enable, filter_linear;
uniform vec3 light : source_color = vec3(1.0, 0.70, 0.27);
uniform vec3 core : source_color = vec3(1.0, 0.92, 0.74);

// 1 it has just left the shield, 0 it is gone
instance uniform float left = 0.0;

varying vec2 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float across = abs(UV.y - 0.5) * 2.0;
	float grain = texture(marble, vec2(dot(world, vec2(0.0021)) + left * 1.7, UV.y * 0.11)).g;
	float front = smoothstep(0.0, 0.08, (1.0 - left) * 7.0 + 0.1 - UV.x) * smoothstep(0.0, 0.05, UV.x) * smoothstep(1.0, 0.94, UV.x);
	float frays = smoothstep(0.0, 0.55, left - 0.55 * grain * (1.0 - left));
	float hot = exp(-across * across * 60.0);
	float halo = exp(-across * across * 7.0) * (1.0 - across) * (0.35 + 0.6 * grain);
	COLOR = vec4(mix(light * halo, core, hot), front * frays);
}
