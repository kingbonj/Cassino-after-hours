shader_type canvas_item;

// The 128-pixel cells contain square enamel mounts. Bevel their outer silhouette.
void fragment() {
	vec2 cell = mod(UV / TEXTURE_PIXEL_SIZE, 128.0);
	vec2 edge = min(cell, vec2(128.0) - cell);
	float corner = edge.x + edge.y;
	COLOR.a *= smoothstep(8.0, 9.0, corner);
}
