// lay: corner, shift per storey, then 1 repeats up and down plus 2 red only names a tone
vec4 drawn(sampler2D drawing, vec4 lay, vec2 q) {
	vec2 at = floor(q - lay.xy);
	vec2 size = vec2(textureSize(drawing, 0));
	float storey = floor(at.y / size.y);
	at.x += storey * lay.z;
	return storey != 0.0 && mod(lay.w, 2.0) < 0.5 ? vec4(0.0) : texelFetch(drawing, ivec2(mod(at, size)), 0);
}
