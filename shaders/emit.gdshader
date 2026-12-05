shader_type spatial;
render_mode unshaded, cull_disabled;
// Flat self-lit colour (visor lights, lasers, tracers, markers) with the same
// vertex snapping as everything else so it never swims against the world.

global uniform float ps1_wobble;
uniform vec4 color : source_color = vec4(1.0);
uniform float pulse = 0.0;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * (VIEW_MATRIX * (MODEL_MATRIX * vec4(VERTEX, 1.0)));
	vec2 grid = vec2(240.0, 135.0);
	vec2 s = floor(clip.xy / clip.w * grid + 0.5) / grid;
	clip.xy = mix(clip.xy, s * clip.w, ps1_wobble);
	POSITION = clip;
}

void fragment() {
	float k = 1.0 - pulse * (0.5 + 0.5 * sin(TIME * 9.0));
	ALBEDO = color.rgb * k * COLOR.rgb;
	ALPHA = color.a * COLOR.a;
}
