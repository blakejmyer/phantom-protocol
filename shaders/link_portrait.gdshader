shader_type canvas_item;
// The SUBVOX link picture: a black-and-white drawing shown as a two-colour
// signal with interference. Dark areas take a deep off-hue, light areas the
// link colour, and a displaced ghost of the picture bleeds in a third hue.

uniform vec3 ink : source_color = vec3(0.02, 0.07, 0.09);
uniform vec3 glow : source_color = vec3(0.35, 0.95, 0.62);
uniform vec3 ghost : source_color = vec3(0.2, 0.5, 0.9);
uniform float talk = 0.0;          // 0..1, the line is live
uniform float seed = 0.0;
uniform float rows = 204.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float lum(sampler2D t, vec2 uv) {
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		return 0.0;
	}
	return dot(texture(t, uv).rgb, vec3(0.30, 0.59, 0.11));
}

void fragment() {
	vec2 uv = UV;
	float row = floor(uv.y * rows);
	float tick = floor(TIME * 24.0);
	float beat = floor(TIME * 3.0);
	// every line wanders a little; more while someone is speaking
	float j = (hash(vec2(row, tick + seed)) - 0.5) * 0.007 * (0.35 + talk);
	j += sin(uv.y * 17.0 + TIME * 2.3 + seed) * 0.0018;
	// now and then a band of lines tears sideways
	float on = step(0.70, hash(vec2(beat, seed + 1.0)));
	float at = hash(vec2(beat, seed + 7.0));
	float band = on * smoothstep(0.07, 0.03, abs(uv.y - at));
	j += band * (hash(vec2(tick, 3.0)) - 0.5) * 0.14;
	// and rarely the whole picture slips a few lines
	float slip = step(0.93, hash(vec2(floor(TIME * 1.5), seed + 11.0))) * 0.03 * hash(vec2(tick, 5.0));
	uv.y = fract(uv.y + slip);
	float split = 0.006 + band * 0.02 + talk * 0.002;
	float l = lum(TEXTURE, vec2(uv.x + j, uv.y));
	float l2 = lum(TEXTURE, vec2(uv.x + j - split, uv.y + 0.004));
	vec3 c = mix(ink, glow, smoothstep(0.05, 0.85, l));
	c = mix(c, mix(glow, vec3(1.0), 0.45), smoothstep(0.85, 1.0, l) * 0.6);
	c += ghost * max(l2 - l, 0.0) * 0.55;
	// scanlines, a slow bright bar, and static
	c *= 0.80 + 0.20 * step(0.5, fract(uv.y * rows * 0.5));
	c += glow * 0.10 * smoothstep(0.05, 0.0, abs(fract(uv.y - TIME * 0.33) - 0.5));
	c += (hash(UV * vec2(180.0, rows) + tick) - 0.5) * 0.11 * (0.5 + talk);
	c *= 0.93 + 0.07 * hash(vec2(tick, seed + 2.0));
	// darker toward the edges of the tube
	vec2 q = UV - 0.5;
	c *= 1.0 - dot(q, q) * 0.9;
	COLOR = vec4(c, 1.0);
}
