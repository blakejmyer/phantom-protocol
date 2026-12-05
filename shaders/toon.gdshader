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
uniform float fade = 1.0;
// suit patterns recolour the jacket: its body, sleeves and collar strips of the atlas
uniform vec3 suit : source_color = vec3(1.0);
// hair: sway weight grows down the lock's strip of the texture
uniform float sway = 0.0;
uniform vec4 sway_rect = vec4(0.0, 0.0, 1.0, 1.0);   // u0, v0, u1, v1 of the lock strip
uniform vec3 wind = vec3(0.0, 0.0, 0.0);              // local-space push (movement, breeze)

varying vec3 v_n;
varying vec3 v_view;
varying vec3 v_wpos;
varying float v_fog;

const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void vertex() {
	vec3 p = VERTEX;
	if (sway > 0.0 && UV.x >= sway_rect.x && UV.x <= sway_rect.z && UV.y >= sway_rect.y && UV.y <= sway_rect.w) {
		float k = (UV.y - sway_rect.y) / (sway_rect.w - sway_rect.y);
		k = k * k * sway;
		float ph = TIME * 5.0 + p.x * 23.0 + p.z * 17.0;
		p += (wind + vec3(sin(ph), 0.0, cos(ph * 0.8)) * (0.25 + length(wind)) * 0.35) * k;
		p.y += length(wind) * k * 0.35;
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
	if (b > vis) {
		discard;
	}
	c = mix(c, vec3(1.0, 0.95, 0.85), flash);
	ALBEDO = mix(c, fog_color, v_fog);
}
