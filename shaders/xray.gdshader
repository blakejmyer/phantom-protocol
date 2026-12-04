shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, depth_test_inverted;
// Second pass for characters: a dithered silhouette drawn only where the
// character is hidden behind level geometry, so the overhead camera never
// loses the player behind a wall.

global uniform float ps1_wobble;
uniform vec3 color : source_color = vec3(0.2, 0.5, 0.48);
uniform float strength = 1.0;

void vertex() {
	vec4 wp = MODEL_MATRIX * vec4(VERTEX, 1.0);
	vec4 clip = PROJECTION_MATRIX * (VIEW_MATRIX * wp);
	vec2 grid = vec2(240.0, 135.0);
	vec2 s = floor(clip.xy / clip.w * grid + 0.5) / grid;
	clip.xy = mix(clip.xy, s * clip.w, ps1_wobble);
	// only count as hidden when the occluder is well in front of the body,
	// so limbs passing behind the torso do not light up
	vec4 vv = VIEW_MATRIX * wp;
	vec4 c2 = PROJECTION_MATRIX * vec4(vv.xyz * (1.0 - 1.1 / length(vv.xyz)), 1.0);
	clip.z = c2.z / c2.w * clip.w;
	POSITION = clip;
}

void fragment() {
	ivec2 p = ivec2(FRAGCOORD.xy);
	if (((p.x + p.y) & 1) == 0 || strength < 0.5) {
		discard;
	}
	ALBEDO = color;
}
