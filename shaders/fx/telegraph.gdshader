shader_type spatial;
// QA-03: ground attack telegraph. One quad per telegraph; the shape is a signed distance field in the
// node's local XZ plane (+Z = forward). Layers, bottom to top: dark contrast stroke outside the edge,
// soft outer glow, dark tinted under-fill, idle ripple, the fill that sweeps out to the edge as the
// windup runs (`progress`), its bright leading front, the bright rim (pulses faster near impact) and
// the impact flash. Anti-aliased with fwidth(), GL Compatibility safe. See documentation/art/TELEGRAPHS.md.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform int shape = 0; // 0 circle, 1 ring, 2 cone, 3 rectangle (line)
uniform float radius = 2.0;
uniform float inner_radius = 1.0;
uniform float half_angle = 0.8; // cone, radians
uniform float rect_length = 6.0;
uniform float rect_width = 2.0;
uniform vec4 tint : source_color = vec4(0.93, 0.22, 0.16, 1.0);
uniform float progress = 0.0; // 0 = windup start, 1 = impact
uniform float flash = 0.0; // impact flash 1 -> 0
uniform float fade = 1.0; // overall alpha (spawn fade-in, release fade-out)
uniform float age = 0.0; // seconds since spawn
uniform float intensity = 1.0; // allied telegraphs are dimmer
uniform int detail = 2; // FX quality tier 0..2

varying vec2 lp;

void vertex() {
	lp = VERTEX.xz;
}

float sd_pie(vec2 p, float ang, float r) {
	vec2 c = vec2(sin(ang), cos(ang));
	p.x = abs(p.x);
	float l = length(p) - r;
	float m = length(p - c * clamp(dot(p, c), 0.0, r));
	return max(l, m * sign(c.y * p.x - c.x * p.y));
}

float sd_box(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

void over(inout vec4 acc, vec3 col, float a) {
	a = clamp(a, 0.0, 1.0);
	acc.rgb = col * a + acc.rgb * (1.0 - a);
	acc.a = a + acc.a * (1.0 - a);
}

void fragment() {
	vec2 p = lp;
	float d;
	float t; // 0..1 along the sweep
	float span; // world length of the sweep
	float thin; // smallest half-size, limits the rim width on small shapes
	if (shape == 1) {
		float mid = 0.5 * (radius + inner_radius);
		float half_w = 0.5 * (radius - inner_radius);
		d = abs(length(p) - mid) - half_w;
		span = max(radius - inner_radius, 0.01);
		t = (length(p) - inner_radius) / span;
		thin = half_w;
	} else if (shape == 2) {
		d = sd_pie(p, half_angle, radius);
		span = radius;
		t = length(p) / radius;
		thin = radius * 0.5;
	} else if (shape == 3) {
		d = sd_box(p - vec2(0.0, rect_length * 0.5), vec2(rect_width * 0.5, rect_length * 0.5));
		span = rect_length;
		t = p.y / rect_length;
		thin = rect_width * 0.5;
	} else {
		d = length(p) - radius;
		span = radius;
		t = length(p) / radius;
		thin = radius;
	}
	float aa = max(fwidth(d), 0.002);
	float inside = 1.0 - smoothstep(-aa, aa, d);
	float rim_w = clamp(thin * 0.2, 0.05, 0.11);
	float rim = inside * (1.0 - smoothstep(rim_w - aa, rim_w + aa, -d));
	float inner_glow = inside * exp(-max(-d, 0.0) / (rim_w * 4.0));
	float stroke = (1.0 - inside) * (1.0 - smoothstep(rim_w * 0.6, rim_w * 1.6 + aa, d));
	float outer_glow = detail > 0 ? (1.0 - inside) * exp(-max(d, 0.0) / 0.22) * (1.0 - smoothstep(0.24, 0.38, d)) : 0.0;

	float pr = clamp(progress, 0.0, 1.0);
	float tt = clamp(t, 0.0, 1.0);
	float aa_t = aa / span;
	float filled = inside * (1.0 - smoothstep(pr - aa_t, pr + aa_t, tt));
	float front_d = abs(tt - pr) * span;
	float front = inside * (1.0 - smoothstep(0.0, 0.16 + aa, front_d)) * (1.0 - smoothstep(0.96, 1.0, pr));

	float ripple = 0.0;
	if (detail > 1) {
		float u = shape == 3 ? p.y + abs(p.x) * 0.55 : tt * span;
		float w = 0.5 + 0.5 * sin((u - age * 2.2) * 6.2831 / 1.15);
		ripple = smoothstep(0.82, 1.0, w) * 0.10 * (1.0 - filled);
	}
	float speed = mix(5.0, 17.0, pr * pr);
	float pulse = detail > 0 ? 0.5 + 0.5 * sin(age * speed) : 0.6;

	vec3 col = tint.rgb;
	vec3 hot = mix(col, vec3(1.0), 0.5);
	vec4 acc = vec4(0.0);
	over(acc, vec3(0.0), 0.5 * stroke);
	over(acc, col, 0.28 * outer_glow);
	over(acc, col * 0.2, 0.2 * inside);
	over(acc, col, (0.08 + ripple) * inside);
	over(acc, col, filled * (0.14 + 0.22 * pr));
	over(acc, col, inner_glow * (0.30 + 0.15 * pulse));
	over(acc, hot, front * 0.75);
	over(acc, hot, rim * mix(0.72, 1.0, pulse));
	over(acc, mix(col, vec3(1.0), 0.2), flash * inside * (0.45 + 0.35 * inner_glow));
	over(acc, vec3(1.0), flash * rim);
	ALBEDO = acc.rgb / max(acc.a, 0.0001);
	ALPHA = clamp(acc.a * fade * intensity, 0.0, 1.0);
}
