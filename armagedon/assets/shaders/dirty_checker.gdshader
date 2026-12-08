shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Suelo a cuadros blanco y negro sucio (zona secreta, GDD §7.4): manchas por ruido en mundo.

uniform vec4 color_a : source_color = vec4(0.78, 0.76, 0.70, 1.0);
uniform vec4 color_b : source_color = vec4(0.06, 0.06, 0.06, 1.0);
uniform vec4 dirt_color : source_color = vec4(0.18, 0.14, 0.09, 1.0);
uniform float tile_size = 0.6;
uniform float dirt_amount : hint_range(0.0, 1.0) = 0.6;
uniform float dirt_scale = 0.35;

varying vec3 world_pos;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz / tile_size;
	float checker = mod(floor(p.x) + floor(p.y), 2.0);
	vec3 base = mix(color_b.rgb, color_a.rgb, checker);
	vec2 q = world_pos.xz * dirt_scale;
	float n = noise(q) * 0.55 + noise(q * 2.7) * 0.3 + noise(q * 9.0) * 0.15;
	float dirt = smoothstep(0.45, 0.85, n) * dirt_amount;
	// Juntas oscuras entre baldosas.
	vec2 g = abs(fract(p) - 0.5);
	float grout = smoothstep(0.47, 0.5, max(g.x, g.y));
	vec3 col = mix(base, base * dirt_color.rgb * 1.6, dirt);
	col *= 1.0 - grout * 0.5;
	col *= 0.85 + 0.15 * hash(floor(p));
	ALBEDO = col;
	ROUGHNESS = 1.0;
}
