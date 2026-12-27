shader_type canvas_item;

// A walker back and forth along a street, with no work on the CPU. INSTANCE_CUSTOM: xy the walk
// from its starting point, z its phase, w its cycle in seconds.
varying vec2 unused;

void vertex() {
	float t = fract(TIME / INSTANCE_CUSTOM.w + INSTANCE_CUSTOM.z);
	float along = abs(t * 2.0 - 1.0);
	// VERTEX is scaled by the instance transform afterwards; undo its scale of 3 units.
	VERTEX += INSTANCE_CUSTOM.xy * along / 3.0;
}

void fragment() {
	COLOR = vec4(0.32, 0.20, 0.12, 1.0);
}
