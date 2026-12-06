shader_type canvas_item;
render_mode unshaded;

uniform sampler2D room : source_color, repeat_disable;
uniform float opened : hint_range(0.0, 1.0) = 0.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 uv = UV;
	vec3 colour = texture(TEXTURE, uv).rgb;
	// Only the movable door leaf, inside the painted jamb. Hinges are on the right.
	vec2 jamb = vec2(.399, .070);
	vec2 leaf = vec2(.150, .573);
	vec2 door = (uv - jamb) / leaf;
	if (opened > 0.0 && all(greaterThanEqual(door, vec2(0.0))) && all(lessThanEqual(door, vec2(1.0)))) {
		float angle = opened * 1.42;
		float across = 1.0 - door.x;
		float depth = 1.0 - across * tan(angle) * .22;
		vec2 timber = vec2(1.0 - across / (cos(angle) * max(depth,.15)), .5 + (door.y - .5) / max(depth,.15));
		colour = texture(room, vec2(.30,.16) + door * vec2(.29,.63)).rgb * .82;
		if (all(greaterThanEqual(timber,vec2(0.0))) && all(lessThanEqual(timber,vec2(1.0)))) {
			colour = texture(TEXTURE, jamb + timber * leaf).rgb * (1.0 - .27 * opened);
		}
	}
	vec2 lamp = (uv - vec2(.30,.16)) / vec2(.15,.23);
	colour += vec3(1.,.69,.38) * exp(-dot(lamp,lamp)) * .009 * sin(TIME * 1.7);
	COLOR = vec4(colour,1.0) * tint;
}
