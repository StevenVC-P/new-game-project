shader_type canvas_item;
render_mode blend_premul_alpha;

// One atlas cell per instance: INSTANCE_CUSTOM.xy is the cell's corner (SpikeCityView).
uniform float uv_size = 0.142857;

void vertex() {
	UV = INSTANCE_CUSTOM.xy + UV * uv_size;
}
