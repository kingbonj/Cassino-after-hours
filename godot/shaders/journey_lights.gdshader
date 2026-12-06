shader_type canvas_item;
render_mode unshaded;

// The ferry and causeway have water at different heights in their paintings.
uniform float waterline = 1.1;
uniform float water_left = 0.0;
uniform bool stars = false;
uniform float phase = 0.0;
varying vec4 tint;
void vertex() { tint = COLOR; }
void fragment() {
	vec2 p = UV;
	float water = smoothstep(waterline,waterline+.08,p.y) * smoothstep(water_left,water_left+.09,p.x);
	p.x += water * .0018 * sin(p.y*115.0 + TIME*2.3 + phase);
	vec4 c = texture(TEXTURE,p);
	float lamp = smoothstep(.16,.45,c.r-c.b)*smoothstep(.47,.82,c.r);
	c.rgb += vec3(1.0,.71,.32)*lamp*(.034*sin(TIME*2.1+phase)+.024*sin(TIME*3.3+p.x*11.0));
	c.rgb += vec3(.35,.52,.8)*water*smoothstep(.3,.75,c.b)*.075*sin(p.y*133.0-TIME*2.0+p.x*8.0);
	if (stars && p.y < .38) {
		c.rgb += vec3(.5,.62,1.0)*smoothstep(.7,.98,c.b)*.12*sin(p.x*98.0+TIME*1.4);
	}
	COLOR = c * tint;
}
