shader_type spatial;
render_mode unshaded, cull_back;
// Cel-shaded characters: a pixel texture under two flat bands of light, with
// the same vertex snap as the rest of the world. Hair sways from the tips.

global uniform float ps1_wobble;
uniform sampler2D tex : source_color, filter_nearest, repeat_disable;
uniform vec3 light_dir = vec3(-0.3, 0.85, 0.42);
uniform vec3 tint = vec3(1.0);
uniform vec3 shadow : source_color = vec3(0.52, 0.56, 0.68);
uniform float band = 0.12;
uniform float rim = 0.0;
// the same states the box figures' shader has, so she can stand in for one
uniform vec3 fog_color : source_color = vec3(0.04, 0.07, 0.07);
uniform float fog_near = 90.0;
uniform float fog_far = 100.0;
uniform float flash = 0.0;
uniform float camo = 0.0;
uniform float shimmer = 0.0;
uniform float dash = 0.0;     // time-dilation dash: pixelled neon blue
uniform float fade = 1.0;
// suit patterns recolour the jacket: its body, sleeves and collar strips of the atlas
uniform vec3 suit : source_color = vec3(1.0);
// Secondary motion. The owner runs a spring for the hair and one for the
// jacket and hands over where each has swung to (mesh space); vertices follow
// by how far down the lock, or how near the jacket's loose front and hem, they are.
uniform vec4 hair_rect = vec4(0.625, 0.0, 0.75, 0.25);     // the lock strip: v runs root to tip
uniform vec4 cloth_rect = vec4(0.25, 0.25, 0.75, 0.5);     // the jacket: u 0/1 front edges, v collar to hem
uniform vec3 hair_push = vec3(0.0);
uniform vec3 cloth_push = vec3(0.0);
uniform float flutter = 0.0;          // 0..1, how hard the air is moving
uniform float unit = 0.01;            // metres to mesh units

varying vec3 v_n;
varying vec3 v_view;
varying vec3 v_wpos;
varying float v_fog;

const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void vertex() {
	vec3 p = VERTEX;
	float ph = TIME * 9.0 + p.x * 2300.0 + p.z * 1700.0 + p.y * 900.0;
	vec3 shake = vec3(sin(ph), sin(ph * 1.3 + 1.0) * 0.4, cos(ph * 0.8)) * flutter * unit;
	if (UV.x >= hair_rect.x && UV.x <= hair_rect.z && UV.y >= hair_rect.y && UV.y <= hair_rect.w) {
		float k = (UV.y - hair_rect.y) / (hair_rect.w - hair_rect.y);
		k *= k;
		p += (hair_push + shake * 0.030) * k;
		p.y += length(hair_push) * k * 0.30;           // swung hair lifts as it trails
	} else if (UV.x >= cloth_rect.x && UV.x <= cloth_rect.z && UV.y >= cloth_rect.y && UV.y <= cloth_rect.w) {
		vec2 q = (UV - cloth_rect.xy) / (cloth_rect.zw - cloth_rect.xy);
		float edge = abs(q.x - 0.5) * 2.0;             // 1 at the open front, 0 at the spine
		float k = smoothstep(0.30, 1.0, q.y) * (0.25 + 0.75 * edge * edge);
		p += (cloth_push + shake * 0.022) * k;
	}
	vec4 wp = MODEL_MATRIX * vec4(p, 1.0);
	v_n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_view = normalize(CAMERA_POSITION_WORLD - wp.xyz);
	v_wpos = wp.xyz;
	vec4 view = VIEW_MATRIX * wp;
	v_fog = clamp((-view.z - fog_near) / (fog_far - fog_near), 0.0, 1.0);
	vec4 clip = PROJECTION_MATRIX * view;
	vec2 grid = vec2(240.0, 135.0);
	vec2 s = floor(clip.xy / clip.w * grid + 0.5) / grid;
	clip.xy = mix(clip.xy, s * clip.w, ps1_wobble);
	POSITION = clip;
}

bool in_rect(vec2 uv, vec4 r) {
	return uv.x >= r.x && uv.x < r.z && uv.y >= r.y && uv.y < r.w;
}

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	// jacket 64,64 128x64; sleeve 0,128 64x48; collar 96,32 64x32 (of 256)
	if (in_rect(UV, vec4(0.25, 0.25, 0.75, 0.5)) || in_rect(UV, vec4(0.0, 0.5, 0.25, 0.6875)) || in_rect(UV, vec4(0.375, 0.125, 0.625, 0.25))) {
		c *= suit;
	}
	vec3 n = normalize(v_n);
	float nl = dot(n, normalize(light_dir));
	float lit = step(band, nl);
	c *= mix(shadow, vec3(1.0), lit) * tint;
	float rm = 1.0 - max(dot(n, v_view), 0.0);
	c += vec3(step(0.72, rm) * lit * rim) * 0.25;
	ivec2 p = ivec2(FRAGCOORD.xy);
	float b = (BAYER[(p.x & 3) + (p.y & 3) * 4] + 0.5) / 16.0;
	float vis = fade;
	if (camo > 0.0) {
		vec3 ir = 0.55 + 0.45 * cos(6.28318 * (v_wpos.y * 1.3 + v_wpos.x * 0.4 + TIME * 0.8 + vec3(0.0, 0.33, 0.67)));
		float line = step(0.5, fract(v_wpos.y * 9.0 - TIME * 1.5));
		vec3 ghost = mix(vec3(0.25, 0.55, 0.52), ir, 0.35 + 0.65 * shimmer) * (0.5 + 0.5 * line + shimmer);
		c = mix(c, ghost, camo);
		vis *= mix(1.0, 0.10 + 0.34 * rm * rm + 0.75 * shimmer, camo);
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
	c = mix(c, vec3(1.0, 0.95, 0.85), flash);
	ALBEDO = mix(c, fog_color, v_fog);
}
