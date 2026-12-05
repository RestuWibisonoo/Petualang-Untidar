shader_type canvas_item;

// Lightweight luminance-preserving pixel-art recolor shader for Petualang Untidar.
// Preserves dark outlines and non-target trim pixels while recoloring skin, hair, or
// default UNTIDAR alma mater jacket fabric cleanly. Works seamlessly with ModularVisuals.modulate.

uniform int recolor_mode = 0; // 0 = off, 1 = skin, 2 = hair, 3 = jacket_yellow
uniform vec4 target_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float intensity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	if (tex.a < 0.05 || recolor_mode == 0 || intensity <= 0.001) {
		COLOR = tex * COLOR;
	} else {
		float luma = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		vec3 out_rgb = tex.rgb;

		if (recolor_mode == 1) {
			// Skin tone: recolor warm peach pixels while protecting dark outlines & eyes
			bool is_skin = (tex.r > 0.50 && tex.g > 0.34 && tex.b > 0.24 && tex.r >= tex.g && tex.g >= tex.b * 0.92);
			if (is_skin) {
				// Normalize around default peach luminance (~0.80)
				float shade = clamp(luma / 0.80, 0.45, 1.22);
				out_rgb = mix(tex.rgb, clamp(target_color.rgb * shade, 0.0, 1.0), intensity);
			}
		} else if (recolor_mode == 2) {
			// Hair: recolor non-outline hair pixels using vibrant luminance ramp for anime tones
			if (luma > 0.15) {
				float shade = clamp(luma / 0.26, 0.58, 1.40);
				out_rgb = mix(tex.rgb, clamp(target_color.rgb * shade, 0.0, 1.0), intensity);
			}
		} else if (recolor_mode == 3) {
			// UNTIDAR yellow jacket fabric: recolor golden-yellow pixels, keep navy/brown trim & outlines intact
			bool is_gold_fabric = (tex.r > 0.52 && tex.g > 0.36 && tex.b < 0.36 && (tex.r - tex.b) > 0.28);
			if (is_gold_fabric) {
				float shade = clamp(luma / 0.72, 0.42, 1.28);
				out_rgb = mix(tex.rgb, clamp(target_color.rgb * shade, 0.0, 1.0), intensity);
			}
		}

		COLOR = vec4(out_rgb, tex.a) * COLOR;
	}
}
