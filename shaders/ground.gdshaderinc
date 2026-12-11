// VS-01k / VS-01c: shared code of the Ashmark ground shaders (GroundKit). Included by
// ground.gdshader (opaque patches) and ground_edge.gdshader (#define SOFT_EDGE: patches with a soft,
// noisy border cut by alpha scissor, so they stay in the opaque pipeline: no sorting, they receive shadows).
//
// Anti-tiling: the detail texture (one tile = `tile` metres) is sampled twice, the second time
// rotated by 33 degrees, scaled and offset; a 64 m macro map blends the two samples (G) and varies
// the brightness (R) and the ember pulse phase (B). Normals are rebuilt in world space, which keeps
// lighting right on rotated patches without relying on the mesh tangents.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D emission_tex : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D macro_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float tile = 8.0;
uniform float macro_tile = 64.0;
uniform float macro_strength : hint_range(0.0, 0.6) = 0.22;
uniform float normal_strength : hint_range(0.0, 2.0) = 1.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.95;
uniform vec4 emission_color : source_color = vec4(1.0);
uniform float emission_energy = 0.0;
uniform float emission_pulse : hint_range(0.0, 1.0) = 0.0;

varying vec2 world_xz;

#ifdef SOFT_EDGE
// Patch size in metres and the width of its soft border; the border is cut along a noisy line that
// follows the macro noise and the texture's own light/dark detail (stones, cracks).
uniform vec2 patch_size = vec2(8.0);
uniform float edge_width = 2.0;
varying vec2 patch_uv;
#endif

// Rotation of the second sample (33 degrees) and its scale.
const mat2 ROT = mat2(vec2(0.8387, 0.5446), vec2(-0.5446, 0.8387));
const float SCALE2 = 0.83;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
#ifdef SOFT_EDGE
	patch_uv = UV;
#endif
}

// Height gradient (dh/du, dh/dv) from an OpenGL-style normal map texel (x = -dh/du, y = +dh/dv).
vec2 grad_of(vec3 texel) {
	vec2 n = texel.xy * 2.0 - 1.0;
	return vec2(-n.x, n.y);
}

void fragment() {
	vec2 uv = world_xz / tile;
	vec2 uv2 = ROT * uv * SCALE2 + vec2(0.37, 0.71);
	vec3 macro = texture(macro_tex, world_xz / macro_tile).rgb;
	float w = smoothstep(0.3, 0.7, macro.g);

	vec3 albedo = mix(texture(albedo_tex, uv).rgb, texture(albedo_tex, uv2).rgb, w);
	ALBEDO = albedo * tint.rgb * mix(1.0 - macro_strength, 1.0 + macro_strength * 0.6, macro.r);
#ifdef SOFT_EDGE
	// m: 1 inside the inner rectangle, falling to 0 at the patch border (rounded corners)
	vec2 dist = min(patch_uv, 1.0 - patch_uv) * patch_size;
	float outside = length(max(vec2(edge_width) - dist, vec2(0.0)));
	float m = 1.0 - clamp(outside / max(edge_width, 0.001), 0.0, 1.0);
	float n1 = texture(macro_tex, world_xz / 13.0 + vec2(0.31, 0.17)).r;
	float n2 = texture(macro_tex, world_xz / 3.7 + vec2(0.53, 0.91)).g;
	float detail = dot(albedo, vec3(0.299, 0.587, 0.114));
	// the noise terms stay within +-0.85, so the straight quad border (m = 0) is always cut away
	float a = m * 2.2 - 0.6 + (n1 - 0.5) * 0.7 + (n2 - 0.5) * 0.45 + (detail - 0.35) * 0.8;
	ALPHA = clamp(a, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	// a slightly darker rim where the patch meets the ground below (grime, not a hard seam)
	ALBEDO *= mix(0.82, 1.0, smoothstep(0.5, 0.85, a));
#endif

	// Both gradients in (u, v) of the first sample; the second is rotated back (chain rule).
	vec2 g1 = grad_of(texture(normal_tex, uv).rgb);
	vec2 g2 = SCALE2 * (transpose(ROT) * grad_of(texture(normal_tex, uv2).rgb));
	vec2 g = mix(g1, g2, w) * normal_strength;
	// u runs along world +X, v along world +Z: the ground normal is (-dh/dx, 1, -dh/dz).
	vec3 n_world = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n_world, 0.0)).xyz);

	ROUGHNESS = clamp(roughness - (macro.b - 0.5) * 0.1, 0.0, 1.0);
	SPECULAR = 0.35;

	if (emission_energy > 0.0) {
		vec3 e = mix(texture(emission_tex, uv).rgb, texture(emission_tex, uv2).rgb, w);
		float pulse = 1.0 + emission_pulse * sin(TIME * 1.3 + macro.b * 6.2832);
		EMISSION = e * emission_color.rgb * emission_energy * pulse;
	}
}
