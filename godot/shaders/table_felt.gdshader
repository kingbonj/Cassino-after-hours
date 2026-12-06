shader_type canvas_item;
render_mode unshaded;

uniform sampler2D textile_mask : filter_nearest_mipmap, repeat_disable;
uniform vec4 dye : source_color;
uniform float cloth_midpoint = 0.25;

varying vec4 vertex_tint;

void vertex() {
	vertex_tint = COLOR;
}

void fragment() {
	vec4 original = texture(TEXTURE, UV);
	vec2 textile = texture(textile_mask, UV).rg;
	// Keep the photographed variation in the cloth even when light ivory is
	// dyed nearly black. A ratio alone loses that variation on pale textiles.
	float nap = dot(original.rgb, vec3(0.299, 0.587, 0.114)) - cloth_midpoint;
	vec3 body = mix(vec3(0.022), vec3(0.979), dye.rgb);
	// Compress strong cushion shadows while retaining small grain differences.
	float shadow = max(-nap, 0.0);
	float glint = max(nap, 0.0);
	vec3 darkening = min(body, (0.62 + body) * shadow / (1.0 + shadow));
	vec3 highlight = min(1.0 - body, (1.30 - 0.65 * body) * glint / (1.0 + glint));
	// The rail shades the nap immediately inside its lip.
	float rail_light = mix(0.79, 1.0, smoothstep(0.0, 1.0, textile.g));
	vec3 dyed = (body - darkening + highlight) * rail_light;
	COLOR = vertex_tint * vec4(mix(original.rgb, dyed, textile.r), original.a);
}
