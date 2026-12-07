shader_type canvas_item;
// Brillo del logo de la pantalla de inicio: barrido diagonal dorado periódico y pulso suave.

uniform float sweep_period = 4.5;
uniform float sweep_width = 0.08;
uniform vec4 shine_color : source_color = vec4(1.0, 0.95, 0.75, 1.0);
uniform float shine_strength = 0.55;
uniform float pulse_strength = 0.06;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float phase = fract(TIME / max(sweep_period, 0.01)) * 2.0 - 0.5;
	float diag = UV.x + (1.0 - UV.y) * 0.25;
	float band = 1.0 - smoothstep(0.0, max(sweep_width, 0.001), abs(diag - phase));
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	float mask = smoothstep(0.35, 0.6, lum);
	vec3 col = tex.rgb * (1.0 + sin(TIME * 2.0) * pulse_strength);
	col = mix(col, shine_color.rgb, band * mask * shine_strength);
	COLOR = vec4(col, tex.a) * COLOR;
}
