shader_type canvas_item;

// Someone going up and down a lane, with no work on the CPU (TownQuartersLayer). INSTANCE_CUSTOM:
// xy the way they walk, z where they are in it, w how many times they walk it in one turn of clock.
uniform float clock = 0.0;
uniform float body = 1.6;

void vertex() {
	float t = fract(clock * INSTANCE_CUSTOM.w + INSTANCE_CUSTOM.z);
	// VERTEX is scaled by the instance afterwards, so undo its size.
	VERTEX += INSTANCE_CUSTOM.xy * abs(t * 2.0 - 1.0) / body;
}

void fragment() {
	vec2 from_middle = UV - vec2(0.5);
	float round_edge = 1.0 - smoothstep(0.4, 0.5, length(from_middle));
	vec3 cloth = mix(vec3(0.36, 0.23, 0.15), vec3(0.90, 0.74, 0.60), step(length(from_middle), 0.2));
	COLOR = vec4(cloth, round_edge);
}
