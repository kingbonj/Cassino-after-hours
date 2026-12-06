shader_type canvas_item;
uniform vec4 tint : source_color;
uniform float motion = 1.0;
uniform vec2 inset = vec2(0.0);
// Pattern order matches CardFoil in the table view.
uniform int pattern = 0;

float beam(float phase, float width) {
	return 1.0 - smoothstep(0.0, width, abs(fract(phase) - 0.5));
}

void fragment() {
	float time = TIME * motion;
	vec2 edge = min(UV, 1.0 - UV);
	float rim = 1.0 - smoothstep(0.008, 0.046, min(edge.x, edge.y));
	float glint = beam(UV.x * 0.66 + UV.y * 0.38 - time * 0.28, 0.11);
	float border = 0.22;
	vec4 foil;

	switch (pattern) {
		case 1: { // Joker: crossing beams.
			float crossing = beam(UV.x + UV.y - time * 0.46, 0.075);
			glint = max(crossing, beam(UV.x - UV.y + time * 0.46, 0.065) * 0.7);
			break;
		}
		case 3: { // Deal item: a soft pulse in the corners.
			float pulse = 0.56 + 0.44 * cos(time * 4.2);
			float corner = min(length(UV - vec2(0.93, 0.09)), length(UV - vec2(0.07, 0.91)));
			glint = (1.0 - smoothstep(0.025, 0.36, corner)) * pulse;
			border += 0.30 * pulse;
			break;
		}
		case 4: { // Keepsake: a pair of travelling sparkles.
			vec2 star = vec2(0.15 + 0.70 * fract(time * 0.37), 0.19 + 0.08 * sin(time * 3.1));
			vec2 delta = abs(UV - star);
			glint = beam(delta.x + 0.5, 0.085) * beam(delta.y + 0.5, 0.025);
			delta = abs(1.0 - UV - star);
			glint += beam(delta.x + 0.5, 0.025) * beam(delta.y + 0.5, 0.085);
			break;
		}
		case 5: { // Build: a stack of upward glints.
			glint = beam(UV.y * 3.0 + time * 0.88, 0.13) * (0.38 + 0.62 * UV.y);
			break;
		}
		case 6: { // Sweep: a band across the whole face.
			glint = beam(UV.x * 0.83 - time * 0.42, 0.16);
			break;
		}
		case 7: { // Streak: two close passes.
			float phase = UV.x * 0.65 - UV.y * 0.55 - time * 0.38;
			glint = max(beam(phase, 0.065), 0.68 * beam(phase + 0.13, 0.06));
			break;
		}
		case 8: { // Purse: glints drop down in three columns.
			float column = floor(UV.x * 3.0);
			vec2 spark = abs(fract(vec2(UV.x * 3.0, UV.y - time * 0.63 + column * 0.28)) - 0.5);
			float cross = min(max(spark.x * 4.0, spark.y), max(spark.x, spark.y * 4.0));
			glint = 1.0 - smoothstep(0.12, 0.20, cross);
			break;
		}
		case 9: { // Suits: light passes between four facets.
			vec2 quadrant = step(vec2(0.5), UV);
			float order = quadrant.x + quadrant.y * (3.0 - 2.0 * quadrant.x);
			glint = beam(order * 0.25 - time * 0.35, 0.22)
				* smoothstep(0.0, 0.14, min(min(edge.x, edge.y), min(abs(UV.x - 0.5), abs(UV.y - 0.5))));
			break;
		}
	}

	if (pattern == 2) {
		// Keep the rose halo at rest and run a brighter highlight across the face.
		vec2 face = (UV - inset) / (1.0 - 2.0 * inset);
		vec2 center = face - 0.5;
		vec2 card_edge = min(face, 1.0 - face);
		float distance = min(card_edge.x, card_edge.y);
		float orbit = atan(center.y, center.x + 0.0001) / TAU;
		float chase = beam(orbit - time * 0.44, 0.33) * motion;
		float sweep = beam(face.x * 0.78 + face.y * 0.48 - time * 0.59, 0.16) * motion;
		float inside = smoothstep(-0.008, 0.005, distance);
		float halo = smoothstep(-0.059, -0.008, distance) * (1.0 - inside);
		rim = inside * (1.0 - smoothstep(0.012, 0.078, distance));
		float shine = max(sweep * inside, chase * rim);
		foil = vec4(mix(tint.rgb, vec3(1.0, 0.88, 0.98), shine * 0.48),
			halo * (0.38 + chase * 0.22) + rim * (0.30 + chase * 0.16) + sweep * inside * 0.30);
	} else {
		float brightness = 1.0 - glint * 0.18 * float(pattern == 3 || pattern == 8);
		foil = vec4(mix(tint.rgb * brightness, vec3(1.0), glint * 0.20), 0.038 + glint * 0.39 + rim * border);
	}
	COLOR = vec4(foil.rgb, foil.a * COLOR.a);
}
