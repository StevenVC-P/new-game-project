shader_type canvas_item;

// Someone going up and down a lane, with no work on the CPU (TownQuartersLayer): the same standing people as the town's own
// (TownFolkPainter), drawn here in the shader because there are too many to work out one by one. INSTANCE_CUSTOM:
// xy the way they walk, z where they are in it, w how many times they walk it in one turn of clock.
uniform float clock = 0.0;
// The size of the quad, in map units.
uniform vec2 body = vec2(5.0, 6.6);

varying flat vec3 cloth;
varying flat vec4 about;  // a skirt (1) or not, a hat (1) or not, the way they go sideways, the step

float luck(float at, float salt) {
	return fract(sin(at * 12.9898 + salt * 78.233) * 43758.5453);
}

void vertex() {
	float t = fract(clock * INSTANCE_CUSTOM.w + INSTANCE_CUSTOM.z);
	// VERTEX is scaled by the instance afterwards, so undo its size. Their feet, near the quad's foot, are on the lane.
	VERTEX += (INSTANCE_CUSTOM.xy * abs(t * 2.0 - 1.0) - vec2(0.0, body.y * 0.32)) / body;
	float one = float(INSTANCE_ID);
	float dye = luck(one, 1.0);
	cloth = dye < 0.25 ? vec3(0.42, 0.50, 0.33) : (dye < 0.5 ? vec3(0.60, 0.36, 0.24) : (dye < 0.75 ? vec3(0.40, 0.44, 0.56) : vec3(0.62, 0.54, 0.38)));
	cloth *= 0.85 + 0.3 * luck(one, 2.0);
	float turned = INSTANCE_CUSTOM.x * (t < 0.5 ? -1.0 : 1.0);
	float step_length = sin(clock * 6.2832 * 24.0 + one * 1.7);
	about = vec4(step(0.5, luck(one, 3.0)), step(0.6, luck(one, 4.0)), sign(turned), step_length);
}

float oval(vec2 at, vec2 radius) {
	return length(at / radius) - 1.0;
}

void fragment() {
	// Map units from between the feet, y upward.
	vec2 at = vec2((UV.x - 0.5) * body.x, (0.82 - UV.y) * body.y);
	vec3 col = vec3(0.05, 0.06, 0.03);
	float cover = 0.30 * (1.0 - step(0.0, oval(at - vec2(0.8, 0.05), vec2(1.5, 0.45))));
	float skirt = about.x;
	float swing = about.w * 0.7;
	// Everyone is two passes: the ink, a little larger, and then the colours on it.
	for (int pass_index = 0; pass_index < 2; pass_index++) {
		float grow = pass_index == 0 ? 0.24 : 0.0;
		bool is_ink = pass_index == 0;
		float leg_half = 0.28 + grow;
		for (int side = -1; side <= 1; side += 2) {
			float foot = float(side) * swing * (1.0 - clamp(at.y / 2.0, 0.0, 1.0));
			if (abs(at.x - foot) < leg_half && at.y > -grow && at.y < 2.0) {
				col = is_ink ? vec3(0.17, 0.12, 0.09) : vec3(0.36, 0.28, 0.20);
				cover = 1.0;
			}
		}
		float hem = mix(1.55, 0.35, skirt);
		float along = clamp((at.y - hem) / (4.0 - hem), 0.0, 1.0);
		float wide = mix(mix(0.85, 1.25, skirt), 0.72, along) + grow;
		if (abs(at.x) < wide && at.y > hem - grow && at.y < 4.05 + grow) {
			col = is_ink ? vec3(0.17, 0.12, 0.09) : cloth * (at.x > 0.25 ? 0.80 : 1.0);
			cover = 1.0;
		}
		vec2 head = at - vec2(0.15 * about.z, 4.75);
		if (oval(head, vec2(0.70, 0.76) + grow) < 0.0) {
			vec3 hair = skirt > 0.5 ? vec3(0.88, 0.84, 0.73) : vec3(0.34, 0.23, 0.15);
			col = is_ink ? vec3(0.17, 0.12, 0.09) : ((head.y > 0.18 || head.x * about.z < -0.32) ? hair : vec3(0.88, 0.71, 0.57));
			cover = 1.0;
		}
		if (skirt < 0.5 && about.y > 0.5 && oval(head - vec2(0.0, 0.42), vec2(1.15, 0.30) + grow) < 0.0) {
			col = is_ink ? vec3(0.17, 0.12, 0.09) : vec3(0.86, 0.72, 0.40);
			cover = 1.0;
		}
	}
	COLOR = vec4(col, cover);
}
