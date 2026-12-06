shader_type canvas_item;
render_mode unshaded;
varying vec4 tint;
void vertex() { tint=COLOR; }
void fragment() {
	vec4 ink = texture(TEXTURE,UV);
	float centre = mod(TIME*.17,1.90)-.34;
	float reflection = 1.0-smoothstep(.0,.066,abs(UV.x-UV.y*.13-centre));
	ink.rgb += reflection * smoothstep(.3,.82,ink.r) * vec3(.27,.22,.14);
	COLOR = tint * ink;
}
