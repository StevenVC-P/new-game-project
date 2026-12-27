shader_type canvas_item;

// The land behind the start menu at dusk: sky, clouds, stars, five ridges going back into haze, and the river that
// comes down between them. TitlePainting draws the homes and trees over it.
#include "res://shaders/natural_palette.gdshaderinc"

uniform float aspect = 1.78;

float layered(vec2 p) {
	float sum = 0.0;
	float amplitude = 0.5;
	for (int octave = 0; octave < 5; octave++) {
		sum += amplitude * vnoise(p, 1.0e6);
		p = p * 2.03 + vec2(17.0, 9.0);
		amplitude *= 0.5;
	}
	return sum / 0.97;
}

vec3 sky(vec2 p) {
	float up = clamp(1.0 - p.y / 0.62, 0.0, 1.0);
	vec3 low = vec3(0.93, 0.55, 0.28);
	vec3 middle = vec3(0.56, 0.32, 0.36);
	vec3 high = vec3(0.10, 0.12, 0.22);
	vec3 col = mix(low, middle, smoothstep(0.0, 0.38, up));
	col = mix(col, high, smoothstep(0.28, 0.95, up));
	// Where the sun went down.
	float glow = exp(-length((p - vec2(aspect * 0.52, 0.56)) * vec2(1.1, 2.4)) * 3.2);
	col += vec3(0.55, 0.30, 0.10) * glow;
	float cloud = layered(vec2(p.x * 2.2 + TIME * 0.004, p.y * 9.0));
	cloud = smoothstep(0.50, 0.72, cloud) * smoothstep(0.0, 0.25, up) * (1.0 - smoothstep(0.7, 1.0, up));
	col = mix(col, mix(vec3(0.98, 0.62, 0.38), vec3(0.34, 0.25, 0.36), smoothstep(0.15, 0.6, up)), cloud * 0.55);
	vec2 cell = floor(p * 90.0);
	float star = step(0.985, hash12(cell)) * smoothstep(0.35, 0.05, length(fract(p * 90.0) - 0.5));
	star *= 0.6 + 0.4 * sin(TIME * (0.6 + hash12(cell + 7.0)) + hash12(cell + 3.0) * 6.28);
	return col + star * smoothstep(0.5, 0.95, up) * 0.75;
}

// How high ridge k stands at x, as the picture's y.
float ridge(float x, int k) {
	float n = float(k);
	float rough = layered(vec2(x * (2.6 - n * 0.28) + n * 31.7, n * 5.3));
	float valley = exp(-pow((x - aspect * 0.52) / (0.18 + n * 0.10), 2.0));
	return 0.44 + n * 0.075 - (rough - 0.5) * (0.42 - n * 0.055) + valley * (0.10 - n * 0.008);
}

void fragment() {
	vec2 p = vec2(UV.x * aspect, UV.y);
	vec3 col = sky(p);
	for (int k = 0; k < 5; k++) {
		float top = ridge(p.x, k);
		float n = float(k) / 4.0;
		float in_it = smoothstep(top - 0.0015, top + 0.0015, p.y);
		vec3 land = mix(vec3(0.50, 0.33, 0.35), vec3(0.055, 0.085, 0.065), pow(n, 0.72));
		// Woods and folds in the ground, clearer as they come near.
		float grain = layered(vec2(p.x * (14.0 - n * 5.0), p.y * (30.0 - n * 10.0)) + float(k) * 11.0);
		land *= 0.86 + 0.32 * grain * (0.4 + n);
		// The last light along the crest, and mist in the valley behind the next ridge.
		land += vec3(0.42, 0.22, 0.10) * exp(-(p.y - top) * 90.0) * (1.0 - n) * 0.55;
		land = mix(land, vec3(0.62, 0.40, 0.36), smoothstep(0.02, 0.16, p.y - top) * (1.0 - n) * 0.5);
		col = mix(col, land, in_it);
	}
	// The river: wide in front, narrow where it leaves the hills.
	float along = clamp((p.y - 0.735) / 0.265, 0.0, 1.0);
	float middle = aspect * 0.52 + sin(along * 4.2 + 0.4) * 0.10 * (0.35 + along);
	float width = mix(0.004, 0.26, pow(along, 1.7));
	float bank = (layered(vec2(p.y * 26.0, 4.0)) - 0.5) * 0.05 * along;
	float water = smoothstep(width, width - 0.004 - along * 0.006, abs(p.x - middle + bank)) * step(0.735, p.y);
	float ripple = layered(vec2(p.x * 9.0, p.y * 85.0 / (0.4 + along) + TIME * 0.10));
	vec3 shine = sky(vec2(p.x + (ripple - 0.5) * 0.10, 0.60 - along * 0.42)) * (0.50 + 0.42 * ripple);
	col = mix(col, shine, water * 0.92);
	// Darker at the edges, where the menu isn't.
	vec2 off = (UV - 0.5) * vec2(1.0, 0.9);
	col *= 1.0 - dot(off, off) * 0.85;
	COLOR = vec4(col, 1.0);
}
