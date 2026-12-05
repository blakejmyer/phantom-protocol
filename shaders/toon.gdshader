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
// hair: sway weight grows down the lock's strip of the texture
uniform float sway = 0.0;
uniform vec4 sway_rect = vec4(0.0, 0.0, 1.0, 1.0);   // u0, v0, u1, v1 of the lock strip
uniform vec3 wind = vec3(0.0, 0.0, 0.0);              // local-space push (movement, breeze)

varying vec3 v_n;
varying vec3 v_view;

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
	vec4 clip = PROJECTION_MATRIX * (VIEW_MATRIX * wp);
	vec2 grid = vec2(240.0, 135.0);
	vec2 s = floor(clip.xy / clip.w * grid + 0.5) / grid;
	clip.xy = mix(clip.xy, s * clip.w, ps1_wobble);
	POSITION = clip;
}

void fragment() {
	vec3 c = texture(tex, UV).rgb;
	vec3 n = normalize(v_n);
	float nl = dot(n, normalize(light_dir));
	float lit = step(band, nl);
	c *= mix(shadow, vec3(1.0), lit) * tint;
	float r = step(0.72, 1.0 - max(dot(n, v_view), 0.0)) * lit * rim;
	ALBEDO = c + vec3(r) * 0.25;
}
