shader_type canvas_item;
render_mode blend_premul_alpha;

// One atlas picture per instance: INSTANCE_CUSTOM.xy is its corner (TownQuartersLayer).
uniform float uv_size = 0.166667;

void vertex() {
	UV = INSTANCE_CUSTOM.xy + UV * uv_size;
}
