shader_type canvas_item;
render_mode unshaded;

uniform bool rowing = false;
uniform bool horse = false;
uniform float stride = 0.0;

void fragment() {
	vec2 p = UV;
	if (rowing) {
		// Oars pivot at the sides of the boat. The prow and its lantern stay rigid.
		float lateral = abs(p.x-.5);
		float tips = smoothstep(.27,.45,lateral) * (1.0-smoothstep(.53,.92,p.y));
		p.y += tips*.033*sin(stride);
		p.x += sign(p.x-.5)*tips*.009*cos(stride);
	}
	if (horse) {
		// The horse's ears rise above the leather apron, independently of the cab.
		float head = (1.0-smoothstep(.10,.21,abs(p.x-.5))) * (1.0-smoothstep(.66,.83,p.y));
		p.y += head*.017*cos(stride*2.0);
		p.x += head*.008*sin(stride);
	}
	COLOR = texture(TEXTURE,clamp(p,vec2(0.0),vec2(1.0)));
}
