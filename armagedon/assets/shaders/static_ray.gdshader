shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Rayo de la ruta secreta (GDD §7.4): rojo, con estática y cortes de interferencia.

uniform vec4 ray_color : source_color = vec4(1.0, 0.08, 0.05, 1.0);
uniform float intensity = 0.35;
uniform float noise_scale = 90.0;
uniform float glitch_rate = 7.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float t = floor(TIME * 24.0);
	float grain = hash(floor(UV * noise_scale) + t);
	// Bandas horizontales que se cortan a ratos (interferencia).
	float band = step(0.82, hash(vec2(floor(UV.y * 22.0), floor(TIME * glitch_rate))));
	float scan = 0.6 + 0.4 * sin(UV.y * 260.0 - TIME * 18.0);
	float flicker = 0.7 + 0.3 * hash(vec2(t, 1.7));
	float a = intensity * scan * flicker * mix(0.55, 1.0, grain) * (1.0 - band * 0.9);
	ALBEDO = mix(ray_color.rgb, vec3(1.0), grain * 0.25);
	ALPHA = clamp(a, 0.0, 1.0);
}
