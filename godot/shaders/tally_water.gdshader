shader_type canvas_item;
render_mode unshaded;

// The damp travels between the two ruled columns under the clerk's description.
uniform bool moving = true;
void fragment() {
	vec2 p = floor(UV * vec2(384., 256.)) / vec2(384., 256.);
	float exchange = moving ? .5 + .5 * cos(TIME * .78) : .88;
	float column = smoothstep(.445, .453, p.x);
	float height = mix(exchange, 1. - exchange, column);
	float crown = .70 + height * .105 + .009 * sin(51. * p.x) + .007 * sin(89. * p.x);
	float inside = smoothstep(.245, .267, p.x) * (1. - smoothstep(.61, .63, p.x));
	inside *= 1. - smoothstep(.84, .867, p.y);
	vec3 c = texture(TEXTURE, UV).rgb;
	float wet = inside * smoothstep(crown - .004, crown + .004, p.y);
	c = mix(c, c * vec3(.54, .72, .76), wet);
	c += vec3(.15,.12,.065) * inside * (1. - smoothstep(.002, .008, abs(p.y - crown)));
	COLOR = vec4(c,1.);
}
