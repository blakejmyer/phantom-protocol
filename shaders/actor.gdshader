shader_type spatial;
render_mode unshaded, cull_back;
// Characters and dynamic props: vertex-coloured low-poly parts lit by the
// baked light sampled at their feet, plus optical-camo and hit-flash states.

global uniform float ps1_wobble;
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform vec3 fog_color : source_color = vec3(0.04, 0.07, 0.07);
uniform float fog_near = 20.0;
uniform float fog_far = 46.0;
uniform float flash = 0.0;
uniform float camo = 0.0;     // 0 visible .. 1 cloaked
uniform float shimmer = 0.0;
uniform float dash = 0.0;     // time-dilation dash: pixelled neon blue  // iridescent burst while the cloak engages
uniform float fade = 1.0;
uniform float wobble_scale = 1.0;  // 0 for far scenery, where vertex snap reads as flicker     // screen-door opacity

varying vec3 v_light;
varying float v_fog;
varying float v_rim;
varying vec3 v_wpos;

const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);


// Highlights roll off instead of clipping: white paint, canvas and lit glass
// top out as a warm off-white and keep their texture.
vec3 shoulder(vec3 c) {
	vec3 k = vec3(0.62);
	vec3 over = max(c - k, vec3(0.0));
	return min(c, k) + over / (1.0 + over / vec3(0.27, 0.27, 0.25));
}

void vertex() {
	vec4 wp = MODEL_MATRIX * vec4(VERTEX, 1.0);
	vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float key = max(dot(n, normalize(vec3(-0.3, 0.85, 0.42))), 0.0);
	float shade = 0.55 + 0.6 * key;
	v_light = (tint * shade + vec3(0.03, 0.04, 0.04)) * COLOR.rgb * 2.0;
	vec3 vdir = normalize(CAMERA_POSITION_WORLD - wp.xyz);
	v_rim = 1.0 - max(dot(n, vdir), 0.0);
	v_wpos = wp.xyz;
	vec4 view = VIEW_MATRIX * wp;
	vec4 clip = PROJECTION_MATRIX * view;
	vec2 grid = vec2(240.0, 135.0);
	vec2 s = floor(clip.xy / clip.w * grid + 0.5) / grid;
	clip.xy = mix(clip.xy, s * clip.w, ps1_wobble * wobble_scale);
	POSITION = clip;
	v_fog = clamp((-view.z - fog_near) / (fog_far - fog_near), 0.0, 1.0);
}

void fragment() {
	vec4 t = texture(atlas, UV);
	vec3 c = t.rgb * v_light;
	ivec2 p = ivec2(FRAGCOORD.xy);
	float b = (BAYER[(p.x & 3) + (p.y & 3) * 4] + 0.5) / 16.0;
	float vis = fade;
	if (camo > 0.0) {
		vec3 ir = 0.55 + 0.45 * cos(6.28318 * (v_wpos.y * 1.3 + v_wpos.x * 0.4 + TIME * 0.8 + vec3(0.0, 0.33, 0.67)));
		float line = step(0.5, fract(v_wpos.y * 9.0 - TIME * 1.5));
		vec3 ghost = mix(vec3(0.25, 0.55, 0.52), ir, 0.35 + 0.65 * shimmer) * (0.5 + 0.5 * line + shimmer);
		c = mix(c, ghost, camo);
		vis *= mix(1.0, 0.10 + 0.34 * v_rim * v_rim + 0.75 * shimmer, camo);
	}
	if (dash > 0.0) {
		float cell = mod(floor(FRAGCOORD.x * 0.5) + floor(FRAGCOORD.y * 0.5), 2.0);
		float scan = step(0.5, fract(v_wpos.y * 9.0 - TIME * 7.0));
		c = mix(c, vec3(0.42, 0.86, 1.0) * (0.8 + 0.5 * scan), dash);
		vis *= mix(1.0, 0.5 + 0.5 * cell, dash * 0.85);
	}
	if (b > vis) {
		discard;
	}
	c = mix(shoulder(c), vec3(1.0, 0.95, 0.85), flash);
	ALBEDO = mix(c, fog_color, v_fog);
}
