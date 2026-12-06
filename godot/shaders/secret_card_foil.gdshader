shader_type canvas_item;
render_mode unshaded;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 copper = texture(TEXTURE, UV);
	// The same engraved back appears in every slot. A shared phase keeps
	// the reflection independent of the card hidden underneath.
	vec2 card = UV * vec2(13.0, 5.0) - vec2(1.0, 4.0);
	float phase = fract(TIME * 0.19) * 2.4 - 0.6;
	float angle = card.x + 0.38 * card.y - phase;
	float glint = 1.0 - smoothstep(0.016, 0.18, abs(angle));
	float bevel = smoothstep(0.24, 0.85, copper.r);
	float facets = 0.7 + 0.3 * cos(35.0 * card.x + 26.0 * card.y);
	vec3 patina = mix(vec3(0.50, 0.24, 0.22), vec3(0.37, 0.39, 0.53),
		smoothstep(-0.11, 0.12, angle));
	copper.rgb += patina * glint * bevel * facets * 0.58;
	COLOR = copper * tint;
}
