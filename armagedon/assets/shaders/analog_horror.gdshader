shader_type canvas_item;
// Terror analógico (GDD §7.4, §13): cinta VHS vieja. Escaneo, tirones de tracking, ruido,
// aberración cromática, color desteñido, viñeta y algún tirón fuerte de imagen.
// Los valores se ajustan en el material de scenes/PostProcess/AnalogHorror.tscn.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float amount : hint_range(0.0, 1.0) = 1.0;
uniform float scanline_strength = 0.18;
uniform float scanline_count = 240.0;
uniform float noise_strength = 0.09;
uniform float aberration = 0.0035;
uniform float tracking_strength = 0.006;
uniform float desaturation = 0.55;
uniform vec3 tint : source_color = vec3(0.92, 1.0, 0.86);
uniform float vignette = 0.55;
uniform float tear_chance = 0.04;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	float frame = floor(TIME * 24.0);
	// Tracking: líneas sueltas que se desplazan en horizontal.
	float line = floor(uv.y * 180.0);
	float jitter = (hash(vec2(line, frame)) - 0.5) * tracking_strength;
	jitter *= step(0.93, hash(vec2(floor(uv.y * 12.0), floor(TIME * 3.0))));
	// Tirón fuerte de imagen a ratos (una banda ancha que se corre).
	float tear_on = step(1.0 - tear_chance, hash(vec2(floor(TIME * 2.0), 7.0)));
	float band_y = hash(vec2(floor(TIME * 2.0), 3.0));
	float in_band = step(abs(uv.y - band_y), 0.06) * tear_on;
	uv.x += (jitter + in_band * 0.04) * amount;
	vec2 off = vec2(aberration * amount, 0.0);
	vec3 col;
	col.r = texture(screen_tex, uv + off).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - off).b;
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	vec3 graded = mix(col, vec3(luma), desaturation) * tint;
	float scan = 1.0 - scanline_strength * (0.5 + 0.5 * sin(SCREEN_UV.y * scanline_count * 6.2832));
	float grain = (hash(SCREEN_UV * 512.0 + frame) - 0.5) * noise_strength;
	vec2 v = SCREEN_UV - 0.5;
	float vig = 1.0 - vignette * dot(v, v) * 2.2;
	vec3 result = (graded * scan + grain) * vig;
	COLOR = vec4(mix(texture(screen_tex, SCREEN_UV).rgb, result, amount), 1.0);
}
