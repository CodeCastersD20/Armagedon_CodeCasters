shader_type canvas_item;

uniform float heal_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float damage_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float flash_intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec3 flash_color = vec3(1.0, 0.8, 0.3);

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

void fragment() {
	if (heal_intensity <= 0.001 && damage_intensity <= 0.001 && flash_intensity <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		// Rejilla pixelada PSX consistente con damage_vignette.gdshader.
		vec2 px_uv = floor(UV * vec2(160.0, 90.0)) / vec2(160.0, 90.0);
		vec2 centered = px_uv * 2.0 - 1.0;
		float edge_dist = length(centered * vec2(0.88, 1.0));
		float border = smoothstep(0.58, 1.28, edge_dist);
		float inner_ring = smoothstep(0.76, 1.18, edge_dist);
		float grain = hash21(px_uv * 48.0 + floor(TIME * 8.0)) * 0.14;

		vec3 accum_color = vec3(0.0);
		float accum_alpha = 0.0;

		if (heal_intensity > 0.001) {
			vec3 heal_col = mix(vec3(0.18, 0.88, 0.42), vec3(0.95, 0.86, 0.34), inner_ring);
			float heal_a = clamp(border * (0.28 + grain) * heal_intensity, 0.0, 0.55);
			accum_color += heal_col * heal_a;
			accum_alpha = max(accum_alpha, heal_a);
		}

		if (damage_intensity > 0.001) {
			vec3 dmg_col = mix(vec3(0.95, 0.24, 0.08), vec3(1.0, 0.72, 0.18), 1.0 - inner_ring);
			float dmg_a = clamp(border * (0.32 + grain) * damage_intensity, 0.0, 0.58);
			accum_color += dmg_col * dmg_a;
			accum_alpha = max(accum_alpha, dmg_a);
		}

		if (flash_intensity > 0.001) {
			float flash_mask = mix(0.22, 0.92, border);
			float flash_a = clamp(flash_mask * 0.42 * flash_intensity, 0.0, 0.50);
			accum_color += flash_color * flash_a;
			accum_alpha = max(accum_alpha, flash_a);
		}

		if (accum_alpha > 0.001) {
			COLOR = vec4(accum_color / max(accum_alpha, 0.001), clamp(accum_alpha, 0.0, 0.65));
		} else {
			COLOR = vec4(0.0);
		}
	}
}
