shader_type canvas_item;
// In-viewport post process: 15-bit colour with a 4x4 ordered dither,
// the signature banding of late-90s console hardware.

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float dither = 1.0;

const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void fragment() {
	vec3 c = texture(screen, SCREEN_UV).rgb;
	ivec2 p = ivec2(FRAGCOORD.xy);
	float b = BAYER[(p.x & 3) + (p.y & 3) * 4] / 16.0 - 0.5;
	c = floor(c * 31.0 + 0.5 + b * dither) / 31.0;
	COLOR = vec4(c, 1.0);
}
