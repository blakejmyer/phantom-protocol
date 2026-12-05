shader_type spatial;
render_mode unshaded, cull_back;
// Static world: atlas texture x baked vertex light, with the PS1 trio of
// vertex snapping, affine texture mapping and linear depth fog.

global uniform float ps1_wobble;
uniform sampler2D atlas : source_color, filter_nearest, repeat_disable;
uniform vec3 fog_color : source_color = vec3(0.04, 0.07, 0.07);
uniform float fog_near = 20.0;
uniform float fog_far = 46.0;
uniform float affine = 0.6;
uniform float wet = 0.0;
uniform vec4 dyn_pos[8];
uniform vec4 dyn_col[8];
uniform vec3 flash = vec3(0.0);

varying vec3 v_light;
varying vec3 v_uvw;
varying float v_fog;
varying vec3 v_wpos;
varying float v_up;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}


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
	vec3 l = COLOR.rgb * 2.0;
	for (int i = 0; i < 8; i++) {
		float r = dyn_pos[i].w;
		if (r > 0.0) {
			vec3 d = dyn_pos[i].xyz - wp.xyz;
			float a = clamp(1.0 - dot(d, d) / (r * r), 0.0, 1.0);
			float nd = max(dot(n, normalize(d)), 0.0) * 0.75 + 0.25;
			l += dyn_col[i].rgb * a * a * nd;
		}
	}
	v_light = l + flash;
	v_wpos = wp.xyz;
	v_up = step(0.9, n.y) * COLOR.a;
	vec4 view = VIEW_MATRIX * wp;
	vec4 clip = PROJECTION_MATRIX * view;
	vec2 grid = vec2(240.0, 135.0);
	vec2 s = floor(clip.xy / clip.w * grid + 0.5) / grid;
	clip.xy = mix(clip.xy, s * clip.w, ps1_wobble);
	POSITION = clip;
	v_uvw = vec3(UV * clip.w, clip.w);
	v_fog = clamp((-view.z - fog_near) / (fog_far - fog_near), 0.0, 1.0);
}

void fragment() {
	vec2 uv = mix(UV, v_uvw.xy / v_uvw.z, affine * ps1_wobble);
	vec4 t = texture(atlas, uv);
	if (t.a < 0.5) {
		discard;
	}
	// texels painted with alpha ~0.8 are self-lit (windows, screens, LEDs)
	float em = step(t.a, 0.9);
	vec3 c = t.rgb * mix(v_light, max(v_light, vec3(1.7)), em);
	if (wet > 0.0 && v_up > 0.5) {
		// rain: pixel-sized glints that flicker on wet ground
		vec2 cell = floor(v_wpos.xz * 9.0);
		float h = hash(cell + floor(TIME * 9.0) * 7.31);
		c += wet * step(0.988, h) * (0.10 + 0.5 * v_light);
	}
	ALBEDO = mix(shoulder(c), fog_color, v_fog);
}
