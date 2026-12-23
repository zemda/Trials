// fog that has sunk to a sheet over the water, seen from above in the light of the moon. needs fog.gdshaderinc
// px from the water up to its top, 0 none
uniform float lake = 0.0;
// px of way through it in which two thirds of a thing are gone
uniform float lake_thick = 150.0;
// from the middle of the view
uniform vec2 moon_at = vec2(-250.0, 165.0);
uniform sampler2D billows : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 moonlight : source_color = vec3(0.74, 0.84, 0.88);

// who moves through it: x of the bow, px from the eye, length, how much
uniform vec4 bows[8];
// how clear the night is
uniform float starlight = 0.0;

float sunk(float way) {
	return 1.0 - exp(-max(way, 0.0) / lake_thick);
}

// two ridges run out from every bow, behind the stern the fog has sunk in
float wake_at(vec2 place, float torn) {
	float wake = 0.0;
	for (int i = 0; i < 8; i++) {
		float after = bows[i].x - place.x;
		if (bows[i].w > 0.0 && after > 0.0 && after < bows[i].z * 6.0) {
			float aside = abs(place.y - bows[i].y);
			float ridge = (aside - 46.0 - after * 0.42) / (9.0 + after * 0.045);
			float hollow = aside / 70.0;
			float fades = exp(-after / (bows[i].z * 1.9));
			wake += bows[i].w * fades * (exp(-ridge * ridge) * smoothstep(0.0, 50.0, after) * (1.1 + torn * 1.6) - 0.9 * exp(-hollow * hollow) * smoothstep(0.9, 1.3, after / bows[i].z));
		}
	}
	return wake;
}

// its top at a place on the screen, high is how far the eye is over it
vec3 lake_at(vec2 at, float high, float time) {
	float down = max(-at.y, 0.5);
	float size = max(down / high, 0.01);
	vec2 place = vec2(view_center.x + at.x / size, EYE / size);
	vec2 aside = vec2(0.6 / size, 0.0);
	vec2 back = vec2(at.x, EYE) * 0.6 / (size * down);
	const vec2 WIDE = vec2(0.00056, 0.00075);
	const vec2 TORN = vec2(0.0016, 0.0024);
	vec2 drift = vec2(time * 0.0011, 0.0);
	float billow = textureGrad(billows, place * WIDE + drift, aside * WIDE, back * WIDE).r;
	float behind = textureGrad(billows, place * WIDE + drift + vec2(-0.02, 0.034), aside * WIDE, back * WIDE).r;
	float shred = textureGrad(billows, place * TORN + drift * 2.4 + 0.3, aside * TORN, back * TORN).r - 0.5;
	// the moon stands behind them: what is high shines, what lies before it is in the shade
	float wake = wake_at(place, shred);
	float crest = (billow - behind) * 2.2 + (billow - 0.5) * 1.3 + shred * 0.7 + wake;
	float column = (at.x - moon_at.x) / (56.0 + down * 0.9);
	column = exp(-column * column);
	vec3 color = fog_at(-down, 0.0) * (1.0 + crest * 0.9);
	color += moonlight * max(wake, 0.0) * (0.13 + 0.26 * column);
	return color + moonlight * column * (0.6 + 0.7 * starlight) * (0.05 + 0.3 * smoothstep(-0.25, 0.6, crest)) * smoothstep(0.0, 26.0, down);
}
