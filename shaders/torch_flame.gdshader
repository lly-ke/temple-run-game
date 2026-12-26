shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform float phase = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	// QuadMesh UV.y is 0 at the top of the card.
	float up = 1.0 - UV.y;
	float t = TIME * 2.6 + phase;
	float n = noise(vec2(UV.x * 3.4, up * 4.2 - t));
	float n2 = noise(vec2(UV.x * 6.0 + 2.0, up * 7.0 - t * 1.35));
	float sway = (n - 0.5) * 0.42 * up;
	float x = (UV.x - 0.5) * 2.0 - sway;
	float width = mix(0.78, 0.06, pow(clamp(up, 0.0, 1.0), 0.82));
	float body = 1.0 - smoothstep(width * 0.42, width, abs(x));
	float base = smoothstep(0.0, 0.07, up);
	float tip = 1.0 - smoothstep(0.68, 1.02, up + (n2 - 0.5) * 0.16);
	float alpha = clamp(body * base * tip, 0.0, 1.0);
	alpha *= 0.62 + 0.38 * n2;
	vec3 col = mix(vec3(1.0, 0.93, 0.42), vec3(1.0, 0.42, 0.06), smoothstep(0.04, 0.62, up));
	col = mix(col, vec3(0.72, 0.1, 0.02), smoothstep(0.58, 1.0, up));
	ALBEDO = col * (1.15 + alpha * 0.85);
	ALPHA = alpha;
}
