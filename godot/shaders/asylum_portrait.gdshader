shader_type canvas_item;
// Keep each sitter's own features and transparent silhouette.
void fragment() {
	vec4 ink = COLOR;
	float skin = smoothstep(0.015,0.16,ink.r-ink.b)*smoothstep(0.14,0.55,ink.r);
	float light = dot(ink.rgb,vec3(0.30,0.56,0.14));
	COLOR = vec4(mix(ink.rgb,vec3(light*1.10+0.06,light*1.02+0.04,light*1.13+0.05),0.85*skin),ink.a);
}
