shader_type canvas_item;
// a picture without an end that runs along itself

// of its own height in a second
uniform float speed = 1.0;

void vertex() {
	UV.y += TIME * speed;
}
