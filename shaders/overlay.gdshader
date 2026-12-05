shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// Ground overlays: vision cones, noise rings, markers. Vertex colour carries
// the tint and alpha; a moving scanline band makes them read as sensor data.

uniform float bands = 1.0;
varying vec3 v_wpos;

void vertex() {
	v_wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float d = UV.x; // distance along the cone / ring, in metres
	float band = 0.82 + 0.18 * step(0.5, fract(d * 1.4 - TIME * 0.9));
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * mix(1.0, band, bands);
}
