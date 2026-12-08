shader_type canvas_item;
// Look PSX del 3D: pixela la imagen a la resolución interna (Nearest), dithering ordenado
// (Bayer 4x4) y cuantización de color. Va en una capa por DEBAJO de la interfaz, así que solo
// afecta al 3D; la interfaz se dibuja encima a la resolución real (stretch canvas_items).

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec2 internal_size = vec2(640.0, 360.0);
uniform bool dither_enabled = true;
uniform float strength : hint_range(0.0, 1.0) = 0.6;
uniform float color_levels : hint_range(2.0, 64.0) = 32.0;

const float BAYER[16] = float[16](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0
);

void fragment() {
	vec2 cell = floor(SCREEN_UV * internal_size);
	vec2 uv = (cell + 0.5) / internal_size;
	vec3 color = texture(screen_tex, uv).rgb;
	if (dither_enabled) {
		ivec2 p = ivec2(mod(cell, 4.0));
		float threshold = BAYER[p.y * 4 + p.x] / 16.0 - 0.5;
		color += threshold * strength / color_levels;
		color = floor(color * color_levels + 0.5) / color_levels;
	}
	COLOR = vec4(color, 1.0);
}
