shader_type canvas_item;
varying vec2 local_pos;
varying vec4 ink;
uniform int count;
uniform vec4 regions[32];
uniform vec4 colours[32];
void vertex() {
	local_pos = VERTEX;
	ink = COLOR;
}
void fragment() {
	for (int i = 0; i < count; i++) {
		vec4 r = regions[i];
		if (all(greaterThanEqual(local_pos, r.xy)) && all(lessThan(local_pos, r.zw))) {
			COLOR = texture(TEXTURE, UV) * vec4(colours[i].rgb, ink.a);
			break;
		}
	}
}
