shader_type canvas_item;
render_mode unshaded;

uniform vec3 far : source_color = vec3(0.5, 0.48, 0.54);
uniform float wide = 256.0;

varying float along;

void vertex() {
	along = VERTEX.x / wide + 0.5;
}

void fragment() {
	COLOR.rgb *= mix(far, vec3(1.0), along);
}
