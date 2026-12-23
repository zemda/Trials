// a flame never burns quite evenly, 1 at its best
float burns(float t, float flicker) {
	return 1.0 - flicker * (0.5 + 0.3 * sin(t * 1.9 + 1.6 * sin(t * 0.7)) + 0.2 * sin(t * 6.1 + 2.0 * sin(t * 1.3)));
}
