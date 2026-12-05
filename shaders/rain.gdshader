shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;
// Rain as one mesh of line segments. Each drop wraps inside a box that
// follows the camera target, so the whole storm is a single draw call.

uniform vec3 center = vec3(0.0);
uniform vec3 box = vec3(36.0, 14.0, 26.0);
uniform float speed = 22.0;
uniform vec3 wind = vec3(1.5, 0.0, 0.6);
uniform vec4 color : source_color = vec4(0.62, 0.74, 0.74, 0.34);

void vertex() {
	// COLOR.rgb is a per-drop random seed, UV.x is 0 at the head, 1 at the tail
	vec3 seed = COLOR.rgb;
	float fall = fract(seed.y + TIME * speed / box.y * (0.8 + 0.4 * seed.x));
	vec3 p;
	p.xz = seed.xz * box.xz;
	p.y = (1.0 - fall) * box.y;
	p.xz += wind.xz * fall * box.y / speed;
	p.xz = center.xz + (fract((p.xz - center.xz) / box.xz + 0.5) - 0.5) * box.xz;
	vec3 dir = normalize(vec3(wind.x, -speed, wind.z));
	p -= dir * UV.x * (0.5 + 0.5 * seed.x);
	VERTEX = p;
}

void fragment() {
	ALBEDO = color.rgb;
	ALPHA = color.a * (1.0 - UV.x * 0.6);
}
