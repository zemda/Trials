uniform float mirror_sum = 0.0;

vec2 upright(vec2 world) {
	return mirror_sum == 0.0 ? world : vec2(world.x, mirror_sum - world.y);
}
