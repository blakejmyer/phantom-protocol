shader_type canvas_item;
// Final upscale of the 480x270 game image to the window.
// Sharp-bilinear keeps pixels crisp at any (even fractional) scale, then an
// optional analog pass adds chroma bleed, scanlines, grain and a vignette.

uniform float scale = 3.0;
uniform int mode = 1; // 0 clean, 1 soft analog, 2 CRT
uniform float time = 0.0;

const vec2 SRC = vec2(480.0, 270.0);

vec3 samp(sampler2D t, vec2 uv) {
	vec2 px = uv * SRC;
	vec2 ip = floor(px);
	vec2 f = px - ip - 0.5;
	float s = max(scale, 1.0);
	float region = max(0.5 - 0.5 / s, 0.0);
	vec2 fo = (f - clamp(f, -region, region)) * s + 0.5;
	return texture(t, (ip + fo) / SRC).rgb;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	vec2 cc = uv * 2.0 - 1.0;
	if (mode == 2) {
		cc *= 1.0 + dot(cc, cc) * 0.014;
		uv = cc * 0.5 + 0.5;
	}
	vec3 c;
	if (mode == 0) {
		c = samp(TEXTURE, uv);
	} else {
		float amt = (mode == 2) ? 1.0 : 0.5;
		float off = 0.7 * amt / SRC.x;
		c.r = samp(TEXTURE, uv + vec2(off, 0.0)).r;
		c.g = samp(TEXTURE, uv).g;
		c.b = samp(TEXTURE, uv - vec2(off, 0.0)).b;
		vec3 soft = texture(TEXTURE, uv).rgb;
		soft += texture(TEXTURE, uv + vec2(1.0 / SRC.x, 0.0)).rgb;
		soft += texture(TEXTURE, uv - vec2(1.0 / SRC.x, 0.0)).rgb;
		c = mix(c, soft / 3.0, 0.22 * amt);
		// scanlines only when there are enough output pixels to resolve them
		float sl = 0.5 + 0.5 * cos(uv.y * SRC.y * 6.28318);
		float sl_amt = ((mode == 2) ? 0.24 : 0.09) * clamp(scale - 2.0, 0.0, 1.0);
		c *= 1.0 - sl_amt * (1.0 - sl);
		c *= 1.0 + sl_amt * 0.5;
		float g = hash(floor(uv * SRC * 2.0) + vec2(time * 61.0, time * 17.0)) - 0.5;
		c += g * 0.022 * amt;
		c *= 1.0 - dot(cc, cc) * 0.10 * amt;
	}
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		c = vec3(0.0);
	}
	COLOR = vec4(c, 1.0);
}
