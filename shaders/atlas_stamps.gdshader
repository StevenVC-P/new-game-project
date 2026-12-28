shader_type canvas_item;

// One engraved symbol of the atlas's sheet per instance (WorldArtLayer): which one is in the instance's own data, the colour of
// the ground it stands on in its colour.

const float SQUARES = 8.0;

void vertex() {
	UV = (UV + INSTANCE_CUSTOM.xy) / SQUARES;
}
