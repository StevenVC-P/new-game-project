shader_type canvas_item;

// Rivers as ribbons (WorldRiverLayer): the mesh gives each bank point its place on the river's course and which way the bank
// lies; how wide the ribbon stands is worked out here, so a change of zoom redraws nothing. The banks' ink is the first half
// of the mesh and the water the second, so that no joint leaves a mark.

uniform float zoom = 1.0;
uniform float small_rivers = 1.0;
uniform vec4 water : source_color = vec4(0.2, 0.4, 0.6, 1.0);
uniform vec4 bank : source_color = vec4(0.1, 0.2, 0.3, 1.0);

varying float across;
varying float half_px;
varying flat vec4 ink;

void vertex() {
	// UV points to the bank; it is longer than one by the river's width in world units.
	float reach = length(UV);
	bool is_bank = COLOR.g > 0.5;
	bool is_major = COLOR.b > 0.5;
	float width_px = max((reach - 1.0) * zoom, is_major ? 1.1 : 0.8);
	half_px = width_px * 0.5;
	ink = water;
	if (is_bank) {
		ink = bank;
		ink.a *= width_px > 1.6 ? 0.75 : 0.0;
		half_px += 0.7;
	}
	ink.a *= is_major ? 1.0 : small_rivers;
	// A pixel more on either side for a soft edge.
	across = (COLOR.r > 0.5 ? 1.0 : -1.0) * (half_px + 1.0);
	VERTEX += UV / reach * (half_px + 1.0) / zoom;
}

void fragment() {
	COLOR = vec4(ink.rgb, ink.a * clamp(half_px - abs(across) + 0.5, 0.0, 1.0));
}
