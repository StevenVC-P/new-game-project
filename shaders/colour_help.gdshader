shader_type canvas_item;
// Moves what a colour-blind player can't see into what they can (GameSettings.COLOURS). What the eye loses is worked out
// with Machado, Oliveira and Fernandes' matrices (2009) in linear light, and added back to the channels it keeps.
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform mat3 seen;
uniform mat3 shift;

vec3 to_linear(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }
vec3 to_screen(vec3 c) { return mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c)); }

void fragment() {
	vec3 colour = to_linear(texture(screen, SCREEN_UV).rgb);
	vec3 lost = colour - clamp(seen * colour, 0.0, 1.0);
	COLOR = vec4(to_screen(clamp(colour + shift * lost, 0.0, 1.0)), 1.0);
}
