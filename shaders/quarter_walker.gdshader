shader_type canvas_item;

// Someone going up and down a lane, with no work on the CPU (TownQuartersLayer): the same standing people as the town's own
// (TownFolkPainter), drawn here in the shader because there are too many to work out one by one. INSTANCE_CUSTOM:
// xy the way they walk, z where they are in it, w how many times they walk it in one turn of clock.
uniform float clock = 0.0;
// The size of the quad, in map units.
uniform vec2 body = vec2(5.4, 7.2);
// How people dress here (TownFolkDress): 0 temperate, 1 cold, 2 warm, 3 steppe, 4 desert, 5 tropical.
uniform int clime = 0;

varying flat vec3 cloth;
varying flat vec3 skin;
varying flat vec4 over;  // what the trade puts over it: its colour, and whether there is any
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
	float trade = luck(one, 5.0);
	over = vec4(trade < 0.15 ? vec3(0.42, 0.28, 0.17) : (trade < 0.28 ? vec3(0.93, 0.91, 0.84) : (trade < 0.40 ? vec3(0.69, 0.40, 0.27) : (trade < 0.52 ? vec3(0.45, 0.50, 0.55) : vec3(0.28, 0.26, 0.25)))), step(trade, 0.60));
	float deep = clamp((clime >= 2 ? float(clime) * 0.14 : 0.0) + 0.3 * luck(one, 6.0), 0.0, 1.0);
	skin = mix(vec3(0.92, 0.76, 0.63), vec3(0.47, 0.31, 0.22), deep);
	float turned = INSTANCE_CUSTOM.x * (t < 0.5 ? -1.0 : 1.0);
	float step_length = sin(clock * 6.2832 * 24.0 + one * 1.7);
	about = vec4(step(0.5, luck(one, 3.0)), step(0.6, luck(one, 4.0)), sign(turned), step_length);
}

// How far outside each shape a place is, in map units: below 0 is inside.
float oval(vec2 at, vec2 radius) {
	return (length(at / radius) - 1.0) * min(radius.x, radius.y);
}

float block(vec2 at, vec2 half_size) {
	vec2 out_by = abs(at) - half_size;
	return max(out_by.x, out_by.y);
}

const vec3 INK = vec3(0.17, 0.12, 0.09);

void fragment() {
	// Map units from between the feet, y upward.
	vec2 at = vec2((UV.x - 0.5) * body.x, (0.82 - UV.y) * body.y);
	// Map units a pixel: an edge is as soft as one.
	float soft = max(fwidth(at.x), 0.0001);
	vec4 shown = vec4(0.05, 0.06, 0.03, 0.30 * clamp(0.5 - oval(at - vec2(0.9, 0.05), vec2(1.7, 0.55)) / soft, 0.0, 1.0));
	float skirt = about.x;
	float swing = about.w * 0.7;
	vec2 head = at - vec2(0.2 * about.z, 4.25);
	float low = mix(clime == 1 || clime == 3 ? 0.65 : (clime == 5 ? 0.9 : 1.15), 0.5, skirt);
	if (clime == 4) {
		low = 0.35;
	}
	bool is_stripped = clime == 5 && skirt < 0.5;
	float along = clamp((at.y - low) / (3.5 - low), 0.0, 1.0);
	float wide = mix(mix(1.17, 1.4, skirt), mix(1.25, 1.1, skirt), along) - 0.45 * smoothstep(0.82, 1.0, along);
	// Everyone is two passes: the ink, a little larger, and then the colours on it.
	for (int pass_index = 0; pass_index < 2; pass_index++) {
		float grow = pass_index == 0 ? 0.25 : 0.0;
		bool is_ink = pass_index == 0;
		vec4 parts[6];
		for (int side = 0; side < 2; side++) {
			float way = float(side) * 2.0 - 1.0;
			float foot = way * 0.45 * (1.0 - abs(about.z) * 0.6) + way * swing * (1.0 - clamp(at.y / 1.5, 0.0, 1.0));
			parts[side] = vec4(mix(clime == 5 ? skin * 0.88 : vec3(0.30, 0.20, 0.13), clime == 2 || clime == 5 ? skin * 0.94 : vec3(0.38, 0.30, 0.22), step(0.5, at.y)), block(at - vec2(foot, 0.75), vec2(mix(0.52, 0.40, step(0.5, at.y)), 0.75)));
		}
		vec3 main_color = clime == 4 ? mix(cloth, vec3(0.90, 0.86, 0.75), 0.45) : cloth;
		if ((is_stripped && at.y > 2.1 && abs(at.y - 2.9 + at.x * 0.9) > 0.3) || (clime == 5 && at.y > 3.1)) {
			main_color = skin;
		}
		bool is_front = abs(at.x - 0.3 * about.z) < 0.55;
		if (over.a > 0.5 && is_front && at.y < 3.1) {
			main_color = over.rgb;
		} else if (skirt > 0.5 && clime < 3 && is_front && at.y < 2.1) {
			main_color = vec3(0.88, 0.84, 0.73);
		} else if (abs(at.y - 1.85) < (clime >= 3 && clime <= 4 ? 0.28 : 0.18)) {
			main_color = clime == 3 ? vec3(0.80, 0.60, 0.24) : (clime == 4 ? cloth * 0.88 : (clime == 1 ? vec3(0.66, 0.24, 0.19) : vec3(0.30, 0.20, 0.13)));
		} else if (clime > 0 && at.y < low + 0.32) {
			// The edge of the coat, the robe or the wrap.
			main_color = clime == 1 ? vec3(0.80, 0.72, 0.60) : (clime == 2 ? vec3(0.90, 0.86, 0.75) : (clime == 5 ? vec3(0.80, 0.60, 0.24) : cloth * 0.75));
		}
		if (clime == 1 && at.y > 3.05) {
			main_color = vec3(0.80, 0.72, 0.60);
		}
		vec3 body_color = main_color * (at.x > 0.45 ? 0.80 : 1.0);
		parts[2] = vec4(body_color, max(abs(at.x) - wide, abs(at.y - (low + 3.5) * 0.5) - (3.5 - low) * 0.5));
		// The near hand, swinging against the feet.
		parts[3] = vec4(skin, oval(at - vec2(1.25 - 0.5 * swing * abs(about.z), 1.75), vec2(0.42)));
		vec3 hair = skirt > 0.5 ? vec3(0.84, 0.76, 0.60) : vec3(0.34, 0.23, 0.15);
		if (clime == 4) {
			hair = mix(vec3(0.88, 0.84, 0.73), cloth, skirt * 0.4);
		} else if (clime == 5) {
			hair = vec3(0.17, 0.12, 0.10);
		}
		parts[4] = vec4((head.y > 0.22 || head.x * about.z < -0.38) ? hair : skin, oval(head, vec2(0.85, 0.92)));
		// The hat of the place, on those who wear one.
		parts[5] = vec4(0.86, 0.72, 0.40, 9.0);
		if (about.y > 0.5 && (skirt < 0.5 || clime == 5)) {
			float crown = block(head - vec2(0.0, 0.85), vec2(0.62, 0.38));
			if (clime == 1) {
				parts[5] = vec4(head.y < 0.72 ? vec3(0.80, 0.72, 0.60) : cloth * 0.7, block(head - vec2(0.0, 0.75), vec2(0.95 - 0.3 * step(0.72, head.y), 0.42)));
			} else if (clime == 3) {
				parts[5] = vec4(head.y < 0.68 ? vec3(0.82, 0.78, 0.68) : vec3(0.56, 0.50, 0.42), max(abs(head.x) - 0.95 + 0.55 * clamp(head.y - 0.5, 0.0, 1.0), abs(head.y - 0.88) - 0.48));
			} else if (clime == 4) {
				parts[5] = vec4(mix(cloth, vec3(0.90, 0.86, 0.75), 0.25), oval(head - vec2(0.0, 0.68), vec2(0.98, 0.46)));
			} else if (clime == 5) {
				parts[5] = vec4(0.80, 0.70, 0.42, max(abs(head.x) - 1.55 * clamp((1.35 - head.y) / 1.0, 0.0, 1.0), 0.32 - head.y));
			} else {
				parts[5] = vec4(0.86, 0.72, 0.40, min(oval(head - vec2(0.0, 0.48), vec2(1.42, 0.34)), crown));
			}
		}
		for (int part = 0; part < 6; part++) {
			float there = clamp(0.5 - (parts[part].a - grow) / soft, 0.0, 1.0);
			vec3 col = is_ink ? INK : parts[part].rgb;
			float whole = there + shown.a * (1.0 - there);
			shown = vec4(whole > 0.0 ? (col * there + shown.rgb * shown.a * (1.0 - there)) / whole : col, whole);
		}
	}
	COLOR = shown;
}
