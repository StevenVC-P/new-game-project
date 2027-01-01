shader_type canvas_item;

// Ground of the town map: the regional landscape magnified (shaders/region_terrain.gdshader
// paints the same land four times smaller). Meadow and farmland in the site's climate colors,
// forest floor under the drawn trees, rock and scree, stone and ore outcrops, trails and paths
// worn by the townsfolk, rutted tracks, and water with banks and beaches. Inputs are small per-tile data textures, so camera moves
// only change uniforms.
//
// Feature edges follow the tile data: masks are smoothly interpolated, so a boundary between
// tiles lies on the tile edge, and the warp that rounds it stays well inside a tile. What the
// player sees as farmland, woods, rock, road, or water is what the town map holds.
//
// The land is drawn as the buildings on it are (TownInk): seen from the south, lit from the northwest. What stands higher
// shows a dark face to the south, throws its shadow east, and has a line of ink along its edge. That holds for rock, which
// rises in ledges, and for the banks above water. Grass, waves and slopes are drawn with short strokes of the pen.

#include "res://shaders/natural_palette.gdshaderinc"

// R rough ground, G water, B fertile, A trees.
uniform sampler2D masks_a : filter_linear;
// R stone deposit, G iron deposit, B road, A sea.
uniform sampler2D masks_b : filter_linear;
// R lake, G water depth (distance from shore), B ground height (water low, rock high, blurred), A rock of any kind.
uniform sampler2D masks_c : filter_linear;
// R trodden ground (0 none, 0.5 trail, 1 path) per route cell: tile middles, the lines between
// tiles, and corners, at half-tile spacing (TownLogistics), so (2W+1) x (2H+1) texels.
uniform sampler2D path_mask : filter_linear;
// R the distance to the middle of the nearest cart track, 1.0 for two tiles or more, G how plain it is there (TownRoadTracks).
uniform sampler2D track_mask : filter_linear, hint_default_white;
uniform vec2 map_tiles = vec2(64.0, 44.0);
uniform vec2 path_cells = vec2(129.0, 89.0);
// Texels of path_mask to a tile: 2 is a texel to each route cell (the quarters), the town's own ways are drawn finer (TownFootWays).
uniform float path_fine = 2.0;
uniform float tile_units = 12.0;
uniform float zoom = 1.5;
// The site's climate (LocalCityMapGenerator / RegionalTerrain.climate_at).
uniform float site_temperature = 0.55;
uniform float site_moisture = 0.6;
// Ground under the drawn trees; matches the climate's tree style (RegionMapStyle.forest_floor_color).
uniform vec3 rock_color = vec3(0.595, 0.58, 0.545);
uniform vec3 forest_floor = vec3(0.18, 0.29, 0.16);
// Shifts the noise per site, so neighbouring towns do not share their ground texture.
uniform vec2 noise_offset = vec2(0.0);
// 0 where more land carries on past this map (TownQuartersLayer).
uniform float rim_shade = 1.0;
// How far the year has gone toward autumn and winter, 0 to 1.
uniform float autumn = 0.0;
uniform float winter = 0.0;
// How much of the open ground lies under snow in winter, 0 to 1.
uniform float snow_cover = 0.0;

const float EDGE_WARP = 0.2;
const float RELIEF = 1.5;
const vec3 INK = vec3(0.15, 0.11, 0.08);
// The heights rock breaks at (rock_field), and how tall each ledge's face is, in tiles.
const vec3 LEDGES = vec3(0.41, 0.97, 1.16);
const float LEDGE_FACE = 0.24;
const float BANK_FACE = 0.24;

varying vec2 map_pos;

void vertex() {
	map_pos = VERTEX;
}

// Cubic B-spline filtering from four bilinear taps (p in tiles), as on the regional map.
vec4 smooth_mask_sized(sampler2D tex, vec2 p, vec2 size) {
	vec2 st = p - 0.5;
	vec2 i = floor(st);
	vec2 f = st - i;
	vec2 f2 = f * f;
	vec2 f3 = f2 * f;
	vec2 w0 = (1.0 / 6.0) * (-f3 + 3.0 * f2 - 3.0 * f + 1.0);
	vec2 w1 = (1.0 / 6.0) * (3.0 * f3 - 6.0 * f2 + 4.0);
	vec2 w2 = (1.0 / 6.0) * (-3.0 * f3 + 3.0 * f2 + 3.0 * f + 1.0);
	vec2 w3 = (1.0 / 6.0) * f3;
	vec2 g0 = w0 + w1;
	vec2 g1 = w2 + w3;
	vec2 h0 = (i - 1.0 + w1 / g0 + 0.5) / size;
	vec2 h1 = (i + 1.0 + w3 / g1 + 0.5) / size;
	return g0.y * (g0.x * texture(tex, h0) + g1.x * texture(tex, vec2(h1.x, h0.y)))
		+ g1.y * (g0.x * texture(tex, vec2(h0.x, h1.y)) + g1.x * texture(tex, h1));
}

vec4 smooth_mask(sampler2D tex, vec2 p) {
	return smooth_mask_sized(tex, p, map_tiles);
}

// Fractal noise in tile units; octaves smaller than a few screen pixels fade to their mean so
// the fitted view stays calm instead of shimmering.
float fbm(vec2 p, float wavelength, int octaves) {
	float sum = 0.0;
	float amplitude = 0.5;
	float norm = 0.0;
	for (int o = 0; o < octaves; o++) {
		float fade = smoothstep(1.5, 4.0, wavelength * tile_units * zoom);
		sum += amplitude * mix(0.5, vnoise((p + noise_offset) / wavelength, 1.0e6), fade);
		norm += amplitude;
		amplitude *= 0.5;
		wavelength *= 0.5;
	}
	return sum / norm;
}

// Large-scale ground height, baked per tile (TownGroundLayer); sampled at three points for the
// lit slope, so it reads one texture.
float base_height(vec2 p) {
	return smooth_mask(masks_c, p).b;
}

// How high rock stands: its tiles' mask, broken up so that its edge and its ledges wander.
float rock_field(vec2 p) {
	float mask = smooth_mask(masks_c, p).a;
	float wander = (fbm(p + vec2(63.0, 27.0), 1.5, 2) - 0.5) * 0.38 * smoothstep(0.15, 0.6, mask);
	return mask + wander + (fbm(p + vec2(163.0, 91.0), 5.5, 2) - 0.5) * 1.3 * smoothstep(0.5, 0.95, mask);
}

// A thin line where `field` passes `level`, of the same width on screen whatever the slope.
float pen_line(float field, float level, float wide) {
	return 1.0 - smoothstep(wide, wide + 1.0, abs(field - level) / max(fwidth(field), 1.0e-5));
}

// Short strokes, one to a cell for a part of the cells: three blades of grass from one foot.
float grass_strokes(vec2 p, float cell, float chance, float tall) {
	vec2 at = p / cell;
	// No two rows start alike, so that the tufts never line up.
	at.x += hash12(vec2(floor(at.y), 5.0));
	vec2 id = floor(at);
	float luck = hash12(id + 7.0);
	if (luck > chance) {
		return 0.0;
	}
	vec2 foot = (vec2(0.18, 0.3) + vec2(hash12(id + 31.0), hash12(id + 57.0)) * vec2(0.64, 0.68)) * cell;
	vec2 local = (fract(at) * cell - foot) / tall;
	float ink = 0.0;
	float thick = max(0.07, 0.6 / (tile_units * zoom * tall));
	for (int blade = 0; blade < 3; blade++) {
		float lean = (float(blade) - 1.0) * 0.55 + (luck / chance - 0.5) * 0.3;
		float up = clamp(-local.y, 0.0, 1.0 - 0.25 * abs(float(blade) - 1.0));
		float off = abs(local.x - (float(blade) - 1.0) * 0.12 - lean * up * up);
		ink = max(ink, (1.0 - smoothstep(thick * 0.6, thick * 1.5, off)) * step(-local.y, 1.0 - 0.25 * abs(float(blade) - 1.0)) * step(0.0, -local.y));
	}
	return ink;
}

// Small stones, one to a cell for a part of the cells: above 0 on a stone's lit top, below 0 in the shade at its foot.
float pebbles(vec2 p, float cell, float chance) {
	vec2 id = floor(p / cell);
	if (hash12(id + 211.0) > chance) {
		return 0.0;
	}
	vec2 local = (fract(p / cell) - 0.3 - vec2(hash12(id + 17.0), hash12(id + 43.0)) * 0.4) * cell;
	float size = mix(0.028, 0.06, hash12(id + 71.0));
	float stone = 1.0 - smoothstep(size * 0.75, size, length(local * vec2(0.85, 1.15)));
	float under = 1.0 - smoothstep(size * 0.75, size * 1.15, length((local - vec2(0.022, 0.026)) * vec2(0.85, 1.15)));
	return stone > 0.0 ? stone : -under;
}

// A small wave, one to a cell for a part of the cells.
float wave_strokes(vec2 p, vec2 cell, float chance) {
	vec2 at = p / cell;
	at.x += 0.5 * mod(floor(at.y), 2.0);
	vec2 id = floor(at);
	if (hash12(id + 91.0) > chance) {
		return 0.0;
	}
	vec2 local = (fract(at) - 0.5) * cell - (vec2(hash12(id + 13.0), hash12(id + 29.0)) - 0.5) * cell * 0.3;
	float reach = cell.x * 0.3;
	float curve = -0.055 * abs(sin(local.x / reach * 3.1416));
	float thick = max(0.016, 0.55 / (tile_units * zoom));
	return (1.0 - smoothstep(thick * 0.6, thick * 1.6, abs(local.y - curve))) * (1.0 - smoothstep(reach * 0.8, reach, abs(local.x)));
}

void fragment() {
	vec2 p = map_pos / tile_units;
	float pixel = 1.0 / (tile_units * zoom);
	vec2 warp = (vec2(fbm(p + vec2(3.1, 9.2), 1.4, 2), fbm(p + vec2(17.3, 1.7), 1.4, 2)) - 0.5) * 2.0 * EDGE_WARP;
	vec2 q = p + warp;

	vec4 a = smooth_mask(masks_a, q);
	vec4 b = smooth_mask(masks_b, q);
	vec4 c = smooth_mask(masks_c, p);
	float edge = max(pixel * 1.2, 0.02);
	float water = smoothstep(0.5 - edge, 0.5 + edge, a.g);
	float sea = smoothstep(0.35, 0.65, b.a);
	float lake = smoothstep(0.35, 0.65, c.r);
	float still_water = max(sea, lake);

	// --- Light: gentle rolling ground, rock standing proud, banks sloping into water ---
	float detail = (fbm(p + vec2(13.0, 7.0), 6.0, 3) - 0.5) * 0.10;
	detail += (fbm(p + vec2(41.0, 3.0), 1.2, 3) - 0.5) * a.r * 0.35;
	float step_size = 0.2;
	float h = base_height(p);
	vec2 gradient = vec2(base_height(p + vec2(step_size, 0.0)) - h, base_height(p + vec2(0.0, step_size)) - h) / step_size;
	gradient += vec2(dFdx(detail), dFdy(detail)) * tile_units * zoom;
	vec3 normal = normalize(vec3(-gradient * RELIEF, 1.0));
	vec3 light = normalize(vec3(-0.55, -0.68, 0.72));
	float shade = clamp(dot(normal, light) / light.z, 0.45, 1.35);

	// --- Open ground: meadow in the site's climate colors ---
	float tone = fbm(p + vec2(71.0, 23.0), 14.0, 3);
	float fine = fbm(p + vec2(5.0, 91.0), 0.5, 3);
	float blades = fbm(p + vec2(31.0, 17.0), 0.12, 2);
	vec3 meadow = biome_color(site_temperature, site_moisture + (tone - 0.5) * 0.18);
	meadow = mix(meadow, vec3(0.60, 0.61, 0.42), 0.45 * (1.0 - smoothstep(0.18, 0.40, site_temperature)));
	meadow = mix(meadow, mix(meadow, vec3(0.72, 0.58, 0.30), 0.38), autumn);
	meadow = mix(meadow, vec3(0.66, 0.60, 0.44), winter * 0.75);
	meadow *= 0.95 + 0.08 * fine + 0.05 * blades;
	// Two washes laid over each other, each with an edge, as a brush leaves them.
	// From far off they run together.
	float washed = mix(0.35, 1.0, smoothstep(0.6, 1.8, zoom));
	float wash = fbm(p + vec2(151.0, 33.0), 5.0, 4);
	meadow *= 1.0 - 0.075 * washed * smoothstep(0.515, 0.545, wash);
	meadow *= 1.0 + 0.055 * washed * smoothstep(0.47, 0.44, fbm(p + vec2(12.0, 118.0), 3.2, 4));

	// Farmland: lusher ground with darker loam showing through in soft patches.
	vec3 land = meadow;
	float rich = a.b + (fbm(p + vec2(2.0, 55.0), 1.6, 5) - 0.5) * 0.75;
	// A thin fringe, then the deep green.
	float fertile = 0.4 * smoothstep(0.30, 0.34, rich) + 0.6 * smoothstep(0.50, 0.55, rich);
	if (fertile > 0.0) {
		vec3 lush = biome_color(site_temperature, max(site_moisture, 0.45) + 0.3) * vec3(0.84, 0.95, 0.74);
		float loam = smoothstep(0.55, 0.75, fbm(p + vec2(33.0, 8.0), 1.6, 3));
		lush = mix(lush, mix(lush, vec3(0.70, 0.60, 0.32), 0.3), autumn);
		lush = mix(lush, vec3(0.50, 0.53, 0.34), winter * 0.55);
		lush = mix(lush, vec3(0.42, 0.34, 0.22), loam * 0.35);
		land = mix(meadow, lush * (0.94 + 0.1 * fine), fertile * 0.8);
	}

	// Grass with the pen, thicker where the darker wash lies, on open ground only.
	float strokes_show = smoothstep(1.7, 2.8, zoom) * (1.0 - smoothstep(0.2, 0.4, a.a)) * (1.0 - smoothstep(0.1, 0.3, c.a));
	if (strokes_show > 0.0) {
		float thickness = 0.10 + 0.62 * smoothstep(0.50, 0.58, wash) + 0.18 * fertile;
		float dark_grass = grass_strokes(p, 0.72, thickness, 0.2);
		float light_grass = grass_strokes(p + vec2(0.31, 0.17), 0.95, thickness * 0.7, 0.17);
		land = mix(land, land * vec3(0.62, 0.68, 0.55), dark_grass * 0.75 * strokes_show);
		land = mix(land, land * 1.22 + vec3(0.03, 0.03, 0.0), light_grass * 0.7 * strokes_show);
	}

	// Slopes: strokes running downhill, dark on the sides turned from the light.
	float slope = length(gradient);
	float steep = smoothstep(0.035, 0.09, length(vec2(base_height(p + vec2(0.5, 0.0)) - base_height(p - vec2(0.5, 0.0)), base_height(p + vec2(0.0, 0.5)) - base_height(p - vec2(0.0, 0.5)))));
	if (steep > 0.0 && a.g < 0.05 && c.a < 0.2 && slope > 0.0) {
		vec2 down = -gradient / slope;
		vec2 id = floor(p / 0.42);
		vec2 local = p - (id + 0.5 + (vec2(hash12(id), hash12(id + 5.0)) - 0.5) * 0.5) * 0.42;
		float along = dot(local, down);
		float across = abs(dot(local, vec2(-down.y, down.x)));
		float thick = max(0.018, 0.5 * pixel);
		float hatch = (1.0 - smoothstep(thick * 0.6, thick * 1.7, across)) * (1.0 - smoothstep(0.12, 0.19, abs(along)));
		float away = clamp(0.5 + 0.7 * dot(down, normalize(vec2(0.62, 0.78))), 0.0, 1.0);
		land = mix(land, land * 0.62, hatch * steep * away * 0.42 * step(hash12(id + 3.0), 0.8));
	}

	// Forest floor under the drawn trees: leaf litter and moss, its edge as ragged as the wood's.
	float forest = smoothstep(0.40, 0.50, a.a + (fbm(p + vec2(88.0, 14.0), 0.9, 3) - 0.5) * 0.5);
	vec3 floor_col = mix(forest_floor * 1.25, land, 0.28) * (0.82 + 0.4 * fbm(p + vec2(207.0, 61.0), 0.7, 3));
	floor_col = mix(floor_col, vec3(0.55, 0.38, 0.20), autumn * 0.4 * smoothstep(0.45, 0.6, fbm(p + vec2(19.0, 7.0), 0.35, 2)));
	floor_col = mix(floor_col, vec3(0.45, 0.37, 0.27), winter * 0.5);
	land = mix(land, floor_col, forest * 0.85);

	// Snow lies in drifts with an edge, thinner on good soil and under trees, so that both still show.
	float drift = fbm(p + vec2(211.0, 143.0), 6.0, 4);
	float bare_from = mix(0.60, 0.27, snow_cover) + 0.07 * fertile + 0.08 * forest;
	float snow = snow_cover > 0.0 ? smoothstep(bare_from, bare_from + 0.025, drift) : 0.0;
	if (snow_cover > 0.0) {
		vec3 white = mix(vec3(0.86, 0.90, 0.95), vec3(0.95, 0.96, 0.97), smoothstep(bare_from, bare_from + 0.12, drift));
		land = mix(land, white, snow * (0.88 - 0.12 * forest));
		// The drift's own shade along its southern edge.
		land *= 1.0 - 0.16 * (1.0 - snow) * smoothstep(bare_from - 0.004, bare_from + 0.02, fbm(p + vec2(211.0, 143.0) - vec2(0.07, 0.10), 6.0, 4));
	}

	// Rock of every kind stands up in ledges: grey where it is only rock, pale where it is stone to quarry, rust where there is ore.
	float rock = 0.0;
	if (c.a > 0.02) {
		float here = rock_field(p);
		float north = rock_field(p - vec2(0.0, LEDGE_FACE));
		float northwest = rock_field(p - vec2(0.34, LEDGE_FACE * 0.9));
		float soft = max(fwidth(here), 0.004);
		// The colour of the ledge above goes down its face.
		vec4 above_b = smooth_mask(masks_b, p - vec2(0.0, 0.1));
		float grain = fbm(p + vec2(29.0, 71.0), 0.45, 3);
		vec3 stone = rock_color * mix(0.90, 1.06, grain);
		stone = mix(stone, mix(rock_color, vec3(0.80, 0.77, 0.69), 0.42) * mix(0.97, 1.10, grain), smoothstep(0.3, 0.5, above_b.r));
		stone = mix(stone, mix(vec3(0.60, 0.40, 0.27), vec3(0.42, 0.32, 0.27), smoothstep(0.45, 0.6, fbm(p + vec2(19.0, 63.0), 1.2, 3))), smoothstep(0.3, 0.5, above_b.g));
		stone = mix(stone, vec3(0.93, 0.95, 0.97), snow * 0.8);
		vec3 face = mix(stone, vec3(0.58, 0.57, 0.55), snow) * mix(vec3(0.50, 0.49, 0.50), vec3(0.66, 0.64, 0.62), vnoise(vec2(p.x * 7.0, p.y * 1.3) + 40.0, 1.0e6));
		float cracks = 1.0 - smoothstep(0.0, 1.4, abs(fbm(p + vec2(4.0, 44.0), 1.3, 2) - 0.5) / max(fwidth(fbm(p + vec2(4.0, 44.0), 1.3, 2)), 1.0e-5));
		// Cracks run a little way and stop.
		float cracked = smoothstep(0.52, 0.60, fbm(p + vec2(77.0, 21.0), 1.6, 2)) * smoothstep(0.8, 1.8, zoom);
		for (int ledge = 0; ledge < 3; ledge++) {
			float level = LEDGES[ledge];
			float top = smoothstep(level - soft, level + soft, here);
			float front = smoothstep(level - soft, level + soft, north) * (1.0 - top);
			float cast = smoothstep(level - soft * 3.0, level + soft * 3.0, northwest) * (1.0 - top) * (1.0 - front);
			land *= 1.0 - 0.33 * cast;
			vec3 lit = stone * (0.90 + 0.06 * float(ledge));
			lit *= 1.0 - cracks * cracked * 0.38 * smoothstep(level + 0.05, level + 0.15, here);
			// Light catches the edge that looks northwest.
			lit *= 1.0 + 0.12 * (1.0 - smoothstep(0.0, 0.13, here - level));
			land = mix(land, lit, top);
			land = mix(land, face, front);
			float wide = 0.13 * zoom;
			land = mix(land, INK, pen_line(here, level, wide) * 0.80);
			land = mix(land, INK, pen_line(north, level, wide * 0.7) * 0.55 * (1.0 - top));
			rock = max(rock, max(top, front));
		}
	}

	// Trodden ground (TownLogistics): a trail is a thin line of flattened, paler grass; a path is
	// bare packed earth up to about a tile wide with a trampled verge. Route cells are half a tile
	// apart, so the mask is sampled at twice the tile resolution (cell k sits at k / 2 tiles). A
	// path cell is 1.0 and a trail 0.5, so a trail never reaches the bare-earth band. Feet have worn the
	// earth a little below the grass: its northwest edge is in shade and its southeast edge catches the light.
	vec2 walked = smooth_mask_sized(path_mask, q * path_fine + 0.5, path_cells).rg;
	float trodden = walked.r;
	float ragged = (fbm(p + vec2(57.0, 29.0), 0.55, 3) - 0.5) * 0.16;
	float gravel = pebbles(p, 0.34, 0.30);
	float near_by = smoothstep(1.3, 2.4, zoom);
	vec3 packed = vec3(0.60, 0.49, 0.34) * (0.88 + 0.20 * fine);
	packed = mix(packed, vec3(0.74, 0.73, 0.70), snow * 0.35);
	if (trodden > 0.02) {
		float flattened = smoothstep(0.15, 0.24, trodden);
		float bare = smoothstep(0.37, 0.43, trodden + ragged);
		vec3 trampled = mix(land, vec3(0.50, 0.46, 0.31), 0.35);
		land = mix(land, trampled, flattened * 0.55);
		// Where most feet go it is paler and harder; toward the sides damp earth and grass come through.
		float worn = smoothstep(0.45, 0.85, trodden + ragged * 1.5);
		vec3 earth = mix(packed * vec3(0.80, 0.78, 0.76), packed, worn);
		float scuffed = smoothstep(0.50, 0.58, fbm(vec2(p.x + 9.0, p.y * 1.7 + 31.0), 0.8, 3));
		earth *= 1.0 - 0.08 * scuffed;
		earth = mix(earth, land, 0.55 * smoothstep(0.56, 0.62, fbm(p + vec2(133.0, 71.0), 0.7, 3)) * (1.0 - worn));
		float upper = smooth_mask_sized(path_mask, (q - vec2(0.07, 0.09)) * path_fine + 0.5, path_cells).r;
		float lower = smooth_mask_sized(path_mask, (q + vec2(0.07, 0.09)) * path_fine + 0.5, path_cells).r;
		earth *= 1.0 - 0.30 * (1.0 - smoothstep(0.37, 0.43, upper + ragged));
		earth *= 1.0 + 0.10 * (1.0 - smoothstep(0.37, 0.43, lower + ragged));
		earth = mix(earth, earth * (gravel > 0.0 ? 1.28 : 0.62), abs(gravel) * near_by * (1.0 - 0.6 * worn));
		land = mix(land, earth, bare * 0.95);
		// The edge the feet have cut, a broken line of the pen.
		float broken = smoothstep(0.40, 0.52, fbm(p + vec2(23.0, 87.0), 0.9, 2));
		land = mix(land, INK, pen_line(trodden + ragged, 0.40, 0.07 * zoom) * 0.34 * broken * flattened);
		// Streets a city has laid with stone (QuarterPlan.pave): setts in courses, each its own grey, seen from close by;
		// from far off a pale even way.
		float laid = smoothstep(0.34, 0.50, walked.g + ragged * 0.5);
		if (laid > 0.0) {
			vec2 sett = p * vec2(5.0, 6.5) + vec2(0.0, 0.25 * sin(p.x * 2.1));
			sett.x += 0.5 * mod(floor(sett.y), 2.0);
			vec2 within = abs(fract(sett) - 0.5);
			float own = fract(sin(dot(floor(sett), vec2(12.9898, 78.233))) * 43758.5453);
			vec3 stone = vec3(0.64, 0.61, 0.54) * (0.90 + 0.16 * mix(0.5, own, near_by) + 0.08 * (fine - 0.5));
			stone *= 1.0 - 0.30 * near_by * smoothstep(0.38, 0.47, max(within.x, within.y));
			stone = mix(stone, vec3(0.80, 0.81, 0.82), snow * 0.4);
			land = mix(land, stone, laid);
		}
	}

	// Road ground: grass trampled short and patchy, with a cart track down its middle (TownRoadTracks): two ruts
	// the wheels have cut, a crown of grass between them, and stones thrown to the sides.
	float road = smoothstep(0.34, 0.56, b.b + ragged * 0.6);
	if (road > 0.0) {
		float patchy = smoothstep(0.44, 0.60, fbm(p + vec2(3.0, 213.0), 1.3, 4));
		vec3 verge = mix(land, vec3(0.62, 0.58, 0.38) * (0.92 + 0.14 * fine), 0.34);
		verge = mix(verge, packed * 0.97, patchy * 0.34);
		land = mix(land, verge, road);
	}
	vec2 track_here = texture(track_mask, (p + warp * 0.35) / map_tiles).rg;
	float off = track_here.r * 2.0;
	if (off < 1.2 && track_here.g > 0.02) {
		// It gives out in patches, the edges first.
		float plain = smoothstep(0.0, 0.5, track_here.g - 0.45 * fbm(p + vec2(77.0, 139.0), 0.9, 3));
		float half_wide = (0.56 + ragged * 1.8) * mix(0.6, 1.0, plain);
		float track = (1.0 - smoothstep(half_wide - 0.07, half_wide + 0.07, off)) * plain;
		vec3 bed = packed * (0.95 + 0.07 * smoothstep(0.5, 0.0, off));
		// The crown the wheels straddle, where the grass holds on.
		float crown = (1.0 - smoothstep(0.07, 0.15, off + ragged * 0.4)) * smoothstep(0.42, 0.54, fbm(p + vec2(171.0, 15.0), 0.9, 3));
		bed = mix(bed, mix(land, meadow, 0.5) * 0.96, crown * 0.75);
		// A rut: dark where the wheel has sunk, a lip of turned earth on its far side.
		float rut = 1.0 - smoothstep(0.035, max(0.085, 1.2 * pixel), abs(off - 0.29));
		float lip = 1.0 - smoothstep(0.02, max(0.06, pixel), abs(off - 0.40));
		float deep = mix(0.45, 1.0, smoothstep(0.8, 2.0, zoom)) * (0.25 + 0.75 * smoothstep(0.40, 0.60, fbm(p + vec2(61.0, 5.0), 1.5, 2)));
		bed *= 1.0 - 0.30 * rut * deep;
		bed *= 1.0 + 0.09 * lip * deep;
		bed = mix(bed, bed * (gravel > 0.0 ? 1.28 : 0.62), abs(gravel) * near_by * smoothstep(0.34, 0.5, off));
		land = mix(land, bed, track * 0.95);
		float broken = smoothstep(0.36, 0.50, fbm(p + vec2(23.0, 87.0), 1.1, 2));
		land = mix(land, INK, pen_line(off, half_wide, 0.06 * zoom) * 0.34 * broken * plain);
	}

	// Shore: sand along the sea, wet earth along rivers and lakes.
	float shore = smoothstep(0.22, 0.42, a.g) * (1.0 - water);
	vec3 bank = mix(vec3(0.50, 0.44, 0.30), vec3(0.42, 0.48, 0.28), fine);
	vec3 sand = vec3(0.86, 0.80, 0.62) * (0.95 + 0.08 * fine);
	land = mix(land, mix(bank, sand, sea), shore * (0.45 + 0.45 * sea) * (1.0 - rock));

	land *= 0.95 + 0.08 * tone;
	land *= mix(shade, 1.0, rock * 0.7);

	vec3 col = land;
	if (a.g > 0.02) {
		// --- Water, lower than the land ---
		float depth = clamp(c.g, 0.0, 1.0);
		vec3 river_col = mix(vec3(0.37, 0.60, 0.64), vec3(0.23, 0.46, 0.57), smoothstep(0.0, 0.5, depth));
		vec3 lake_col = mix(vec3(0.33, 0.57, 0.63), vec3(0.16, 0.36, 0.50), smoothstep(0.0, 0.7, depth));
		vec3 sea_col = mix(vec3(0.42, 0.66, 0.68), vec3(0.24, 0.46, 0.60), smoothstep(0.0, 0.4, depth));
		sea_col = mix(sea_col, vec3(0.11, 0.25, 0.42), smoothstep(0.4, 1.0, depth));
		vec3 water_col = mix(river_col, lake_col, lake);
		water_col = mix(water_col, sea_col, sea);
		// Glossy streaks of reflected sky, laid on in long washes with an edge.
		float gloss = fbm(vec2(p.x * 0.5, p.y * 1.6) + vec2(8.0, 2.0), 2.0, 3);
		water_col += vec3(0.045, 0.055, 0.055) * smoothstep(0.55, 0.60, gloss);
		// Lines following the shore, thinning out as it falls away, and broken so that they lap.
		float off_shore = depth * 6.0;
		float lapping = smoothstep(0.42, 0.52, fbm(p + vec2(50.0, 9.0), 1.1, 2));
		float rings = pen_line(a.g, 0.72, 0.05 * zoom) * 0.8 + pen_line(a.g, 0.93, 0.03 * zoom) * 0.45;
		water_col = mix(water_col, vec3(0.80, 0.91, 0.91), clamp(rings, 0.0, 1.0) * lapping * 0.6);
		float waves = wave_strokes(p, vec2(1.25, 0.62), 0.30) * smoothstep(0.8, 1.8, off_shore) * smoothstep(0.7, 1.5, zoom);
		water_col = mix(water_col, mix(water_col * 1.35 + 0.05, water_col * 0.72, step(0.5, hash12(floor(p / 1.25) + 3.0))), waves * 0.6);
		water_col = mix(water_col, vec3(0.80, 0.87, 0.90), winter * 0.28 * (1.0 - sea) * smoothstep(1.0, 0.0, off_shore));

		// The bank: where the land just to the north ends, its earth shows down to the water, and shades it.
		float north_water = smooth_mask(masks_a, q - vec2(0.0, BANK_FACE)).g;
		float shade_water = smooth_mask(masks_a, q - vec2(0.22, BANK_FACE * 1.9)).g;
		float cut = 1.0 - smoothstep(0.5 - edge, 0.5 + edge, north_water);
		water_col *= 1.0 - 0.26 * (1.0 - smoothstep(0.42, 0.58, shade_water));
		vec3 earth_face = mix(vec3(0.43, 0.33, 0.22), vec3(0.33, 0.25, 0.17), vnoise(vec2(p.x * 6.0, p.y * 2.0) + 80.0, 1.0e6));
		earth_face = mix(earth_face, vec3(0.70, 0.62, 0.45), sea);
		water_col = mix(water_col, earth_face, cut * (1.0 - 0.35 * sea));
		water_col = mix(water_col, INK, pen_line(north_water, 0.5, 0.06 * zoom) * 0.5);
		col = mix(land, water_col, water);
		col = mix(col, INK, pen_line(a.g, 0.5, 0.12 * zoom) * 0.75);
		float surf = (1.0 - smoothstep(0.55, 0.75, a.g)) * water * sea * (1.0 - cut) * smoothstep(0.45, 0.6, fbm(p + vec2(91.0, 7.0), 0.6, 2));
		col = mix(col, vec3(0.92, 0.95, 0.94), surf * 0.65);
	}

	// The board's edge darkens slightly, like the rim of a model base.
	float border = min(min(p.x, p.y), min(map_tiles.x - p.x, map_tiles.y - p.y));
	col *= mix(1.0, mix(0.82, 1.0, smoothstep(0.0, 1.2, border)), rim_shade);

	// Where the quarters' land carries on past this map, this ground gives way to theirs over the last tile and a half:
	// each knows only its own trees and shores, and at a sharp edge the two didn't meet.
	COLOR = vec4(col, mix(smoothstep(0.0, 1.5, border), 1.0, rim_shade));
}
