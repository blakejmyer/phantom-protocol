shader_type spatial;
render_mode unshaded, cull_disabled;
// The ground rushing past under the maglev: ballast, sleepers and two guide
// rails per track, all procedural so it can scroll forever.

uniform vec3 fog_color : source_color = vec3(0.04, 0.07, 0.07);
uniform float fog_near = 20.0;
uniform float fog_far = 46.0;
uniform float speed = 38.0;
uniform float track_a = 0.0;   // z of the track under the train
uniform float track_b = 6.0;   // z of the parallel track
uniform vec3 light_pos = vec3(0.0, -100.0, 0.0);

varying vec3 v_wpos;
varying float v_fog;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec3 track(vec3 base, float u, float dz) {
	vec3 c = base;
	float a = abs(dz);
	if (a < 2.1) {
		c *= 0.8;
		// sleepers
		if (a < 1.7 && fract(u / 1.3) < 0.42) {
			c = vec3(0.16, 0.17, 0.16);
		}
		// guide rails
		if (abs(a - 1.15) < 0.14) {
			c = vec3(0.30, 0.36, 0.37) + 0.10 * step(0.5, fract(u * 0.37));
		}
		// centre conductor strip
		if (a < 0.16) {
			c = vec3(0.10, 0.22, 0.22);
		}
	}
	return c;
}

void vertex() {
	vec4 wp = MODEL_MATRIX * vec4(VERTEX, 1.0);
	v_wpos = wp.xyz;
	vec4 view = VIEW_MATRIX * wp;
	POSITION = PROJECTION_MATRIX * view;
	v_fog = clamp((-view.z - fog_near) / (fog_far - fog_near), 0.0, 1.0);
}

void fragment() {
	float u = v_wpos.x + TIME * speed;
	// chunky streaked ballast: stretched along the direction of travel
	vec2 cell = vec2(floor(u * 0.6), floor(v_wpos.z * 5.0));
	float n = hash(cell);
	vec3 c = vec3(0.11, 0.14, 0.15) * (0.6 + 0.8 * n);
	c = track(c, u, v_wpos.z - track_a);
	c = track(c, u, v_wpos.z - track_b);
	// trackside light sweeping past
	vec3 d = light_pos - v_wpos;
	float l = clamp(1.0 - dot(d, d) / 260.0, 0.0, 1.0);
	c += c * vec3(2.6, 2.0, 1.2) * l * l;
	ALBEDO = mix(c, fog_color, v_fog);
}
