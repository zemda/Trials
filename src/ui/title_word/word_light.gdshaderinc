uniform float front = 1.3;
uniform float level = 1.0;
uniform float pulse = -1.0;

const float SOFT = 0.1;

float lit(float way) {
	return clamp((front - way) / SOFT, 0.0, 1.0) * level;
}

float head(float way) {
	return exp(-abs(front - way) * 16.0) * (1.0 - smoothstep(1.0, 1.15, front));
}

float echo(float way) {
	float off = (pulse - way) * 6.0;
	return exp(-off * off);
}
